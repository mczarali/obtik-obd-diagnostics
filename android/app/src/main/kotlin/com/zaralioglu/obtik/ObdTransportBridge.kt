package com.zaralioglu.obtik

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothGatt
import android.bluetooth.BluetoothGattCallback
import android.bluetooth.BluetoothGattCharacteristic
import android.bluetooth.BluetoothGattDescriptor
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothProfile
import android.bluetooth.BluetoothSocket
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanResult
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.util.ArrayDeque
import java.util.UUID
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicLong
import java.util.concurrent.atomic.AtomicReference
import kotlin.concurrent.thread

/**
 * Android Bluetooth Classic (SPP/RFCOMM) ve BLE (GATT) OBD-II taşıma köprüsü.
 *
 * Faz 2A.2 Sağlamlaştırması:
 * - FFF0 (RX: FFF1, TX: FFF2) öncelikli, FFE0/FFE1 yedekli GATT karakteristik seçimi.
 * - requestMtu(512) sonrası 2500ms zaman aşımı koruması (yanıt gelmezse güvenli 20B düşüşü).
 * - Tüm BLE yazma parçaları tek kanallı sıralı kuyruktan geçer; önceki parçanın
 *   `onCharacteristicWrite` onayı tamamlanmadan sonraki parça asla gönderilmez.
 * - Android 13+ (API 33 / TIRAMISU) yeni `writeCharacteristic` API'si ile eski API ayrımı.
 */
class ObdTransportBridge(
    private val activity: Activity,
    messenger: BinaryMessenger
) : MethodChannel.MethodCallHandler {

    companion object {
        const val METHOD_CHANNEL = "com.zaralioglu.obtik/obd_transport"
        const val RX_EVENT_CHANNEL = "com.zaralioglu.obtik/obd_rx"
        const val STATE_EVENT_CHANNEL = "com.zaralioglu.obtik/obd_state"
        const val REQUEST_BT_PERMISSIONS = 4012
        const val REQUEST_PICK_ODX_FILE = 4013
        private const val MAX_ODX_IMPORT_BYTES = 25L * 1024L * 1024L

        private val SPP_UUID: UUID = UUID.fromString("00001101-0000-1000-8000-00805F9B34FB")
        private val CCCD_UUID: UUID = UUID.fromString("00002902-0000-1000-8000-00805f9b34fb")

        private const val UUID_SVC_FFF0 = "0000fff0-0000-1000-8000-00805f9b34fb"
        private const val UUID_CHR_FFF1 = "0000fff1-0000-1000-8000-00805f9b34fb"
        private const val UUID_CHR_FFF2 = "0000fff2-0000-1000-8000-00805f9b34fb"
        private const val UUID_SVC_FFE0 = "0000ffe0-0000-1000-8000-00805f9b34fb"
        private const val UUID_CHR_FFE1 = "0000ffe1-0000-1000-8000-00805f9b34fb"
        private const val UUID_SVC_AE00 = "0000ae00-0000-1000-8000-00805f9b34fb"
        private const val UUID_SVC_NUS = "6e400001-b5a3-f393-e0a9-e50e24dcca9e"

        private val SERVICE_PRIORITY = listOf(
            UUID_SVC_FFF0,
            UUID_SVC_FFE0,
            UUID_SVC_AE00,
            UUID_SVC_NUS
        )

        private const val BLE_MTU_TIMEOUT_MS = 2500L
        private const val BLE_CHUNK_ACK_TIMEOUT_MS = 2500L
    }

    private data class QueuedBleWrite(
        val chunks: ArrayDeque<ByteArray>,
        val result: MethodChannel.Result
    )

    private val mainHandler = Handler(Looper.getMainLooper())
    private val methodChannel = MethodChannel(messenger, METHOD_CHANNEL)
    private val rxChannel = EventChannel(messenger, RX_EVENT_CHANNEL)
    private val stateChannel = EventChannel(messenger, STATE_EVENT_CHANNEL)

    private var rxSink: EventChannel.EventSink? = null
    private var stateSink: EventChannel.EventSink? = null
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingFilePickResult: MethodChannel.Result? = null

    private val bluetoothAdapter: BluetoothAdapter? by lazy {
        val manager = activity.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
        manager?.adapter
    }

    // Classic SPP kaynakları (nesil sayacı + kilit ile çift yanıt ve eski iş parçacığı koruması)
    private val sppLock = Any()
    private val sppConnectionGen = AtomicLong(0)
    private var connectingSppSocket: BluetoothSocket? = null
    private var sppSocket: BluetoothSocket? = null
    private var sppInput: InputStream? = null
    private var sppOutput: OutputStream? = null

    // BLE GATT kaynakları ve tek kanallı sıralı yazma kuyruğu
    private var bleGatt: BluetoothGatt? = null
    private var bleWriteChar: BluetoothGattCharacteristic? = null
    private val pendingConnectResult = AtomicReference<MethodChannel.Result?>(null)
    private var pendingBleTimeoutRunnable: Runnable? = null
    private var pendingMtuTimeoutRunnable: Runnable? = null
    private val bleScanInProgress = AtomicBoolean(false)
    @Volatile
    private var negotiatedBlePayloadSize = 20

    private val gattWriteLock = Any()
    private val bleWriteQueue: ArrayDeque<QueuedBleWrite> = ArrayDeque()
    private var activeBleWrite: QueuedBleWrite? = null
    private var chunkAckTimeoutRunnable: Runnable? = null

    init {
        methodChannel.setMethodCallHandler(this)
        rxChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                rxSink = events
            }

            override fun onCancel(arguments: Any?) {
                rxSink = null
            }
        })
        stateChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                stateSink = events
            }

            override fun onCancel(arguments: Any?) {
                stateSink = null
            }
        })
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "ensureBluetoothPermissions" -> handleEnsurePermissions(result)
            "scanDevices" -> {
                val type = call.argument<String>("connectionType") ?: "bluetoothClassic"
                handleScanDevices(type, result)
            }
            "connectDevice" -> {
                val address = call.argument<String>("address") ?: ""
                val type = call.argument<String>("connectionType") ?: "bluetoothClassic"
                handleConnectDevice(address, type, result)
            }
            "writeBytes" -> {
                val bytes = call.argument<ByteArray>("bytes")
                if (bytes == null) {
                    result.error("INVALID_ARGS", "Gönderilecek bayt dizisi eksik.", null)
                } else {
                    handleWriteBytes(bytes, result)
                }
            }
            "disconnectDevice" -> {
                disconnectInternal()
                result.success(null)
            }
            "pickOdxPdxFile" -> handlePickOdxPdxFile(result)
            else -> result.notImplemented()
        }
    }

    private fun requiredPermissions(): Array<String> {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            arrayOf(
                Manifest.permission.BLUETOOTH_SCAN,
                Manifest.permission.BLUETOOTH_CONNECT
            )
        } else {
            arrayOf(
                Manifest.permission.ACCESS_FINE_LOCATION,
                Manifest.permission.BLUETOOTH,
                Manifest.permission.BLUETOOTH_ADMIN
            )
        }
    }

    private fun hasAllPermissions(): Boolean {
        return requiredPermissions().all { perm ->
            ContextCompat.checkSelfPermission(activity, perm) == PackageManager.PERMISSION_GRANTED
        }
    }

    private fun handleEnsurePermissions(result: MethodChannel.Result) {
        if (hasAllPermissions()) {
            result.success(true)
            return
        }
        if (pendingPermissionResult != null) {
            result.error("PERMISSION_BUSY", "Bluetooth izin istemi zaten açık.", null)
            return
        }
        pendingPermissionResult = result
        ActivityCompat.requestPermissions(activity, requiredPermissions(), REQUEST_BT_PERMISSIONS)
    }

    fun onRequestPermissionsResult(requestCode: Int, grantResults: IntArray): Boolean {
        if (requestCode != REQUEST_BT_PERMISSIONS) return false
        val allGranted = grantResults.isNotEmpty() &&
            grantResults.all { it == PackageManager.PERMISSION_GRANTED }
        pendingPermissionResult?.success(allGranted)
        pendingPermissionResult = null
        return true
    }

    private fun handlePickOdxPdxFile(result: MethodChannel.Result) {
        if (pendingFilePickResult != null) {
            result.error("PICKER_BUSY", "Dosya seçici zaten açık.", null)
            return
        }
        pendingFilePickResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
        }
        try {
            @Suppress("DEPRECATION")
            activity.startActivityForResult(intent, REQUEST_PICK_ODX_FILE)
        } catch (e: Exception) {
            pendingFilePickResult = null
            result.error("PICKER_FAILED", "Dosya seçici açılamadı: ${e.message}", null)
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_PICK_ODX_FILE) return false
        val pending = pendingFilePickResult ?: return true
        pendingFilePickResult = null
        if (resultCode != Activity.RESULT_OK || data?.data == null) {
            pending.success(null)
            return true
        }
        val uri: Uri = data.data!!
        thread(start = true, name = "obtik-odx-copy") {
            try {
                val rawName = resolveDisplayName(uri) ?: "imported.pdx"
                val sanitized = rawName.replace(Regex("[^a-zA-Z0-9._-]"), "_").trimStart('.')
                val safeName = "${System.currentTimeMillis()}_${if (sanitized.isEmpty()) "imported.pdx" else sanitized}"
                val dir = File(activity.cacheDir, "odx_imports").apply { mkdirs() }
                val dest = File(dir, safeName)
                var copied = 0L
                activity.contentResolver.openInputStream(uri)?.use { input ->
                    FileOutputStream(dest).use { output ->
                        val buf = ByteArray(16 * 1024)
                        while (true) {
                            val read = input.read(buf)
                            if (read <= 0) break
                            copied += read
                            if (copied > MAX_ODX_IMPORT_BYTES) {
                                dest.delete()
                                throw IOException("Seçilen ODX/PDX dosyası 25 MB güvenlik sınırını aşıyor.")
                            }
                            output.write(buf, 0, read)
                        }
                    }
                } ?: throw IOException("Seçilen dosya okunamadı.")
                mainHandler.post { pending.success(dest.absolutePath) }
            } catch (e: Exception) {
                mainHandler.post {
                    pending.error("ODX_COPY_ERROR", e.message ?: "Dosya kopyalama hatası", null)
                }
            }
        }
        return true
    }

    private fun resolveDisplayName(uri: Uri): String? {
        activity.contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
            ?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                    if (idx >= 0) return cursor.getString(idx)
                }
            }
        return uri.lastPathSegment
    }

    @SuppressLint("MissingPermission")
    private fun handleScanDevices(type: String, result: MethodChannel.Result) {
        val adapter = bluetoothAdapter
        if (adapter == null || !adapter.isEnabled) {
            result.error("BT_DISABLED", "Bluetooth kapalı veya desteklenmiyor.", null)
            return
        }
        if (!hasAllPermissions()) {
            result.error("BT_PERMISSION", "Bluetooth izinleri verilmedi.", null)
            return
        }

        if (type == "ble") {
            if (!bleScanInProgress.compareAndSet(false, true)) {
                result.error("SCAN_BUSY", "BLE cihaz taraması zaten devam ediyor.", null)
                return
            }
            val scanner = adapter.bluetoothLeScanner
            if (scanner == null) {
                bleScanInProgress.set(false)
                result.success(emptyList<Map<String, Any?>>())
                return
            }
            val found = linkedMapOf<String, Map<String, Any?>>()
            val callback = object : ScanCallback() {
                override fun onScanResult(callbackType: Int, scanResult: ScanResult) {
                    val dev = scanResult.device ?: return
                    val addr = dev.address ?: return
                    found[addr] = mapOf(
                        "id" to addr,
                        "name" to (dev.name ?: "BLE OBD-II Cihazı"),
                        "address" to addr,
                        "rssi" to scanResult.rssi,
                        "isPaired" to (dev.bondState == BluetoothDevice.BOND_BONDED)
                    )
                }
            }
            scanner.startScan(callback)
            mainHandler.postDelayed({
                try {
                    scanner.stopScan(callback)
                } catch (_: Exception) {
                }
                bleScanInProgress.set(false)
                result.success(found.values.toList())
            }, 3500)
        } else {
            val paired = adapter.bondedDevices?.map { dev ->
                mapOf(
                    "id" to dev.address,
                    "name" to (dev.name ?: "Bluetooth OBD-II"),
                    "address" to dev.address,
                    "rssi" to null,
                    "isPaired" to true
                )
            } ?: emptyList()
            result.success(paired)
        }
    }

    @SuppressLint("MissingPermission")
    private fun handleConnectDevice(address: String, type: String, result: MethodChannel.Result) {
        val adapter = bluetoothAdapter
        if (adapter == null || !adapter.isEnabled) {
            result.error("BT_DISABLED", "Bluetooth adaptörü etkin değil.", null)
            return
        }
        if (!hasAllPermissions()) {
            result.error("BT_PERMISSION", "Bluetooth bağlantı izni eksik.", null)
            return
        }

        disconnectInternal(emitDisconnected = false)
        emitState("connecting")

        val device = try {
            adapter.getRemoteDevice(address)
        } catch (e: IllegalArgumentException) {
            emitState("error")
            result.error("INVALID_ADDRESS", "Geçersiz Bluetooth adresi: $address", null)
            return
        }

        if (type == "ble") {
            connectBle(device, result)
        } else {
            connectClassicSpp(device, result)
        }
    }

    @SuppressLint("MissingPermission")
    private fun connectClassicSpp(device: BluetoothDevice, result: MethodChannel.Result) {
        val myGen = sppConnectionGen.incrementAndGet()
        val resultReplied = AtomicBoolean(false)

        fun replySuccessOnce() {
            if (resultReplied.compareAndSet(false, true)) {
                mainHandler.post { result.success(null) }
            }
        }

        fun replyErrorOnce(code: String, message: String) {
            if (resultReplied.compareAndSet(false, true)) {
                mainHandler.post { result.error(code, message, null) }
            }
        }

        thread(start = true, name = "obtik-spp-connect-$myGen") {
            var activeSocket: BluetoothSocket? = null
            try {
                bluetoothAdapter?.cancelDiscovery()

                var socket = device.createRfcommSocketToServiceRecord(SPP_UUID)
                activeSocket = socket
                synchronized(sppLock) {
                    if (sppConnectionGen.get() != myGen) {
                        throw IOException("Bağlantı isteği yeni işlemle iptal edildi.")
                    }
                    connectingSppSocket = socket
                }

                try {
                    socket.connect()
                } catch (_: IOException) {
                    try {
                        socket.close()
                    } catch (_: Exception) {
                    }
                    if (sppConnectionGen.get() != myGen) {
                        throw IOException("Bağlantı isteği yeni işlemle iptal edildi.")
                    }
                    val method = device.javaClass.getMethod(
                        "createRfcommSocket",
                        Int::class.javaPrimitiveType
                    )
                    socket = method.invoke(device, 1) as BluetoothSocket
                    activeSocket = socket
                    synchronized(sppLock) {
                        if (sppConnectionGen.get() != myGen) {
                            throw IOException("Bağlantı isteği yeni işlemle iptal edildi.")
                        }
                        connectingSppSocket = socket
                    }
                    socket.connect()
                }

                val input = socket.inputStream
                val output = socket.outputStream
                val adopted = synchronized(sppLock) {
                    if (connectingSppSocket === socket) {
                        connectingSppSocket = null
                    }
                    if (sppConnectionGen.get() != myGen) {
                        false
                    } else {
                        sppSocket = socket
                        sppInput = input
                        sppOutput = output
                        true
                    }
                }
                if (!adopted) {
                    try {
                        socket.close()
                    } catch (_: Exception) {
                    }
                    replyErrorOnce("SPP_CANCELLED", "Bluetooth bağlantı isteği iptal edildi.")
                    return@thread
                }

                emitState("connected")
                replySuccessOnce()

                val buffer = ByteArray(1024)
                while (sppConnectionGen.get() == myGen) {
                    val readCount = input.read(buffer)
                    if (readCount <= 0) {
                        throw IOException("Bluetooth akışı sonlandı.")
                    }
                    val chunk = buffer.copyOf(readCount)
                    mainHandler.post { rxSink?.success(chunk) }
                }
            } catch (e: Exception) {
                try {
                    activeSocket?.close()
                } catch (_: Exception) {
                }

                val isStillCurrent = sppConnectionGen.get() == myGen
                synchronized(sppLock) {
                    if (connectingSppSocket === activeSocket) {
                        connectingSppSocket = null
                    }
                    if (isStillCurrent && sppSocket === activeSocket) {
                        try {
                            sppInput?.close()
                        } catch (_: Exception) {
                        }
                        try {
                            sppOutput?.close()
                        } catch (_: Exception) {
                        }
                        sppInput = null
                        sppOutput = null
                        sppSocket = null
                    }
                }

                if (!isStillCurrent) {
                    // Yeni bir bağlantı/koparma işlemi bu iş parçacığını kasıtlı sonlandırdı:
                    // ASLA yeni soketi kapatma, ASLA sahte 'error' basma ve ASLA çift yanıt verme!
                    replyErrorOnce("SPP_CANCELLED", "Önceki Bluetooth bağlantı isteği iptal edildi.")
                    return@thread
                }

                if (resultReplied.compareAndSet(false, true)) {
                    emitState("error")
                    val root = (e as? java.lang.reflect.InvocationTargetException)?.targetException ?: e
                    val detail = root.message ?: root.javaClass.simpleName
                    mainHandler.post {
                        result.error(
                            "SPP_CONNECT_FAILED",
                            "Bluetooth SPP bağlantısı kurulamadı: $detail",
                            null
                        )
                    }
                } else {
                    // Bağlantı kurulduktan sonra beklenmedik akış kopması
                    emitState("disconnected")
                }
            }
        }
    }

    @SuppressLint("MissingPermission")
    private fun connectBle(device: BluetoothDevice, result: MethodChannel.Result) {
        pendingConnectResult.set(result)
        negotiatedBlePayloadSize = 20
        val discoveryStarted = AtomicBoolean(false)

        val timeoutRunnable = Runnable {
            val pending = pendingConnectResult.getAndSet(null) ?: return@Runnable
            disconnectInternal()
            mainHandler.post {
                emitState("error")
                pending.error("CONNECT_TIMEOUT", "BLE bağlantı süresi doldu.", null)
            }
        }
        pendingBleTimeoutRunnable = timeoutRunnable
        mainHandler.postDelayed(timeoutRunnable, 12_000)

        fun startDiscoveryOnce(gatt: BluetoothGatt) {
            pendingMtuTimeoutRunnable?.let { mainHandler.removeCallbacks(it) }
            pendingMtuTimeoutRunnable = null
            if (discoveryStarted.compareAndSet(false, true)) {
                gatt.discoverServices()
            }
        }

        fun completeConnectSuccess() {
            pendingBleTimeoutRunnable?.let { mainHandler.removeCallbacks(it) }
            pendingBleTimeoutRunnable = null
            pendingMtuTimeoutRunnable?.let { mainHandler.removeCallbacks(it) }
            pendingMtuTimeoutRunnable = null
            val pending = pendingConnectResult.getAndSet(null)
            mainHandler.post {
                emitState("connected")
                pending?.success(null)
            }
        }

        fun completeConnectError(code: String, message: String) {
            pendingBleTimeoutRunnable?.let { mainHandler.removeCallbacks(it) }
            pendingBleTimeoutRunnable = null
            pendingMtuTimeoutRunnable?.let { mainHandler.removeCallbacks(it) }
            pendingMtuTimeoutRunnable = null
            val pending = pendingConnectResult.getAndSet(null)
            mainHandler.post {
                emitState("error")
                pending?.error(code, message, null)
            }
        }

        bleGatt = device.connectGatt(
            activity,
            false,
            object : BluetoothGattCallback() {
                override fun onConnectionStateChange(gatt: BluetoothGatt, status: Int, newState: Int) {
                    if (status != BluetoothGatt.GATT_SUCCESS) {
                        completeConnectError("BLE_GATT_ERROR", "BLE bağlantı hatası (durum=$status)")
                        disconnectInternal()
                        return
                    }
                    if (newState == BluetoothProfile.STATE_CONNECTED) {
                        // requestMtu(512) yanıt vermezse 2500ms sonra güvenli 20B moduna düşüp servis keşfine geç
                        val mtuFallback = Runnable {
                            negotiatedBlePayloadSize = 20
                            startDiscoveryOnce(gatt)
                        }
                        pendingMtuTimeoutRunnable = mtuFallback
                        mainHandler.postDelayed(mtuFallback, BLE_MTU_TIMEOUT_MS)

                        if (!gatt.requestMtu(512)) {
                            negotiatedBlePayloadSize = 20
                            startDiscoveryOnce(gatt)
                        }
                    } else if (newState == BluetoothProfile.STATE_DISCONNECTED) {
                        pendingBleTimeoutRunnable?.let { mainHandler.removeCallbacks(it) }
                        pendingBleTimeoutRunnable = null
                        pendingMtuTimeoutRunnable?.let { mainHandler.removeCallbacks(it) }
                        pendingMtuTimeoutRunnable = null
                        if (pendingConnectResult.get() != null) {
                            completeConnectError("BLE_DISCONNECTED", "BLE cihazı el sıkışma sırasında koptu.")
                            disconnectInternal()
                        } else {
                            disconnectInternal()
                            mainHandler.post { emitState("disconnected") }
                        }
                    }
                }

                override fun onMtuChanged(gatt: BluetoothGatt, mtu: Int, status: Int) {
                    negotiatedBlePayloadSize =
                        if (status == BluetoothGatt.GATT_SUCCESS && mtu > 23) {
                            (mtu - 3).coerceIn(20, 244)
                        } else {
                            20
                        }
                    startDiscoveryOnce(gatt)
                }

                override fun onServicesDiscovered(gatt: BluetoothGatt, status: Int) {
                    if (status != BluetoothGatt.GATT_SUCCESS) {
                        completeConnectError("BLE_SERVICE_ERROR", "BLE servisleri keşfedilemedi.")
                        disconnectInternal()
                        return
                    }

                    val (writeChar, notifyChar) = resolveBleCharacteristics(gatt)
                    if (writeChar == null || notifyChar == null) {
                        completeConnectError(
                            "BLE_CHAR_MISSING",
                            "Uyumlu OBD-II BLE yazma/bildirim karakteristiği bulunamadı."
                        )
                        disconnectInternal()
                        return
                    }

                    bleWriteChar = writeChar
                    gatt.setCharacteristicNotification(notifyChar, true)
                    val descriptor = notifyChar.getDescriptor(CCCD_UUID)
                    if (descriptor == null) {
                        completeConnectSuccess()
                        return
                    }

                    val cccdValue = if ((notifyChar.properties and BluetoothGattCharacteristic.PROPERTY_NOTIFY) != 0) {
                        BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE
                    } else {
                        BluetoothGattDescriptor.ENABLE_INDICATION_VALUE
                    }

                    val writeStarted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        gatt.writeDescriptor(
                            descriptor,
                            cccdValue
                        ) == BluetoothGatt.GATT_SUCCESS
                    } else {
                        @Suppress("DEPRECATION")
                        descriptor.value = cccdValue
                        @Suppress("DEPRECATION")
                        gatt.writeDescriptor(descriptor)
                    }
                    if (!writeStarted) {
                        completeConnectError(
                            "BLE_DESCRIPTOR_ERROR",
                            "BLE bildirim tanımlayıcısı (CCCD) yazılamadı."
                        )
                        disconnectInternal()
                    }
                }

                override fun onDescriptorWrite(
                    gatt: BluetoothGatt,
                    descriptor: BluetoothGattDescriptor,
                    status: Int
                ) {
                    if (status == BluetoothGatt.GATT_SUCCESS) {
                        completeConnectSuccess()
                    } else {
                        completeConnectError(
                            "BLE_DESCRIPTOR_ERROR",
                            "BLE bildirim aboneliği reddedildi (durum=$status)."
                        )
                        disconnectInternal()
                    }
                }

                override fun onCharacteristicWrite(
                    gatt: BluetoothGatt,
                    characteristic: BluetoothGattCharacteristic,
                    status: Int
                ) {
                    handleBleChunkWriteCompleted(status == BluetoothGatt.GATT_SUCCESS, status)
                }

                @Suppress("DEPRECATION")
                override fun onCharacteristicChanged(
                    gatt: BluetoothGatt,
                    characteristic: BluetoothGattCharacteristic
                ) {
                    val data = characteristic.value ?: return
                    mainHandler.post { rxSink?.success(data.copyOf()) }
                }

                override fun onCharacteristicChanged(
                    gatt: BluetoothGatt,
                    characteristic: BluetoothGattCharacteristic,
                    value: ByteArray
                ) {
                    mainHandler.post { rxSink?.success(value.copyOf()) }
                }
            },
            BluetoothDevice.TRANSPORT_LE
        )
    }

    /**
     * FFF0 (RX: FFF1, TX: FFF2) birincil, FFE0 (FFE1) ikincil, diğer OBD servisleri yedek.
     */
    private fun resolveBleCharacteristics(
        gatt: BluetoothGatt
    ): Pair<BluetoothGattCharacteristic?, BluetoothGattCharacteristic?> {
        // 1. Birincil kesin eşleşme: FFF0 -> FFF2 (TX) & FFF1 (RX)
        val fff0 = gatt.services.firstOrNull { it.uuid.toString().lowercase() == UUID_SVC_FFF0 }
        if (fff0 != null) {
            val fff1 = fff0.characteristics.firstOrNull { it.uuid.toString().lowercase() == UUID_CHR_FFF1 }
            val fff2 = fff0.characteristics.firstOrNull { it.uuid.toString().lowercase() == UUID_CHR_FFF2 }
            if (fff1 != null && fff2 != null) {
                return fff2 to fff1
            }
        }

        // 2. İkincil kesin eşleşme: FFE0 -> FFE1 (ortak TX/RX)
        val ffe0 = gatt.services.firstOrNull { it.uuid.toString().lowercase() == UUID_SVC_FFE0 }
        if (ffe0 != null) {
            val ffe1 = ffe0.characteristics.firstOrNull { it.uuid.toString().lowercase() == UUID_CHR_FFE1 }
            if (ffe1 != null) {
                return ffe1 to ffe1
            }
        }

        // 3. Genel özellik bazlı sıralı arama
        val orderedServices = gatt.services.sortedBy { svc ->
            val idx = SERVICE_PRIORITY.indexOf(svc.uuid.toString().lowercase())
            if (idx >= 0) idx else SERVICE_PRIORITY.size
        }

        var writeChar: BluetoothGattCharacteristic? = null
        var notifyChar: BluetoothGattCharacteristic? = null
        for (service in orderedServices) {
            for (ch in service.characteristics) {
                val props = ch.properties
                val isWritable = (props and BluetoothGattCharacteristic.PROPERTY_WRITE) != 0 ||
                    (props and BluetoothGattCharacteristic.PROPERTY_WRITE_NO_RESPONSE) != 0
                val isNotifiable = (props and BluetoothGattCharacteristic.PROPERTY_NOTIFY) != 0 ||
                    (props and BluetoothGattCharacteristic.PROPERTY_INDICATE) != 0

                if (writeChar == null && isWritable) writeChar = ch
                if (notifyChar == null && isNotifiable) notifyChar = ch
            }
            if (writeChar != null && notifyChar != null) break
        }
        return writeChar to notifyChar
    }

    @SuppressLint("MissingPermission")
    private fun handleWriteBytes(bytes: ByteArray, result: MethodChannel.Result) {
        val (out, activeSock) = synchronized(sppLock) { sppOutput to sppSocket }
        if (out != null && activeSock?.isConnected == true) {
            thread(start = true, name = "obtik-spp-write") {
                try {
                    out.write(bytes)
                    out.flush()
                    mainHandler.post { result.success(null) }
                } catch (e: Exception) {
                    mainHandler.post {
                        result.error("SPP_WRITE_ERROR", "Bluetooth yazma hatası: ${e.message}", null)
                    }
                }
            }
            return
        }

        val gatt = bleGatt
        val writeChar = bleWriteChar
        if (gatt != null && writeChar != null) {
            val chunkSize = negotiatedBlePayloadSize.coerceIn(20, 244)
            val chunkDeque = ArrayDeque<ByteArray>()
            var offset = 0
            while (offset < bytes.size) {
                val end = minOf(offset + chunkSize, bytes.size)
                chunkDeque.addLast(bytes.copyOfRange(offset, end))
                offset = end
            }
            if (chunkDeque.isEmpty()) {
                result.success(null)
                return
            }

            synchronized(gattWriteLock) {
                bleWriteQueue.addLast(QueuedBleWrite(chunkDeque, result))
                if (activeBleWrite == null) {
                    pumpNextBleChunkLocked()
                }
            }
            return
        }

        result.error("NOT_CONNECTED", "Aktif Bluetooth OBD-II bağlantısı yok.", null)
    }

    /**
     * Tek kanallı sıralı BLE parça pompalayıcısı: Her parça gönderildikten sonra
     * `onCharacteristicWrite` gelmeden sıradaki parça gönderilmez.
     */
    @SuppressLint("MissingPermission")
    private fun pumpNextBleChunkLocked() {
        val gatt = bleGatt
        val writeChar = bleWriteChar
        if (gatt == null || writeChar == null) {
            failAllQueuedBleWritesLocked("NOT_CONNECTED", "BLE bağlantısı yazma sırasında koptu.")
            return
        }

        var current = activeBleWrite
        if (current == null) {
            current = bleWriteQueue.pollFirst() ?: return
            activeBleWrite = current
        }

        val nextChunk = current.chunks.pollFirst()
        if (nextChunk == null) {
            val finishedResult = current.result
            activeBleWrite = null
            mainHandler.post { finishedResult.success(null) }
            pumpNextBleChunkLocked()
            return
        }

        // QueuedWrites desteklemeyen adaptörlerde tutarlı onCharacteristicWrite onayı için
        // PROPERTY_WRITE varsa WRITE_TYPE_DEFAULT öncelikli kullanılır.
        val writeType = if ((writeChar.properties and BluetoothGattCharacteristic.PROPERTY_WRITE) != 0) {
            BluetoothGattCharacteristic.WRITE_TYPE_DEFAULT
        } else {
            BluetoothGattCharacteristic.WRITE_TYPE_NO_RESPONSE
        }

        chunkAckTimeoutRunnable?.let { mainHandler.removeCallbacks(it) }
        lateinit var timeoutTask: Runnable
        timeoutTask = Runnable {
            handleBleChunkWriteCompleted(false, -1, expectedTimeoutTask = timeoutTask)
        }
        chunkAckTimeoutRunnable = timeoutTask
        mainHandler.postDelayed(timeoutTask, BLE_CHUNK_ACK_TIMEOUT_MS)

        val started = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            gatt.writeCharacteristic(writeChar, nextChunk, writeType) == BluetoothGatt.GATT_SUCCESS
        } else {
            @Suppress("DEPRECATION")
            writeChar.writeType = writeType
            @Suppress("DEPRECATION")
            writeChar.value = nextChunk
            @Suppress("DEPRECATION")
            gatt.writeCharacteristic(writeChar)
        }

        if (!started) {
            chunkAckTimeoutRunnable?.let { mainHandler.removeCallbacks(it) }
            chunkAckTimeoutRunnable = null
            val failed = activeBleWrite
            activeBleWrite = null
            if (failed != null) {
                mainHandler.post {
                    failed.result.error("BLE_WRITE_ERROR", "BLE parçası GATT kuyruğuna yazılamadı.", null)
                }
            }
            pumpNextBleChunkLocked()
        }
    }

    private fun handleBleChunkWriteCompleted(
        success: Boolean,
        gattStatus: Int,
        expectedTimeoutTask: Runnable? = null
    ) {
        synchronized(gattWriteLock) {
            if (expectedTimeoutTask != null && chunkAckTimeoutRunnable !== expectedTimeoutTask) {
                return
            }
            chunkAckTimeoutRunnable?.let { mainHandler.removeCallbacks(it) }
            chunkAckTimeoutRunnable = null
            val current = activeBleWrite ?: return
            if (!success) {
                activeBleWrite = null
                mainHandler.post {
                    current.result.error(
                        "BLE_WRITE_ERROR",
                        "BLE parça yazma onayı başarısız (durum=$gattStatus).",
                        null
                    )
                }
                pumpNextBleChunkLocked()
                return
            }

            if (current.chunks.isEmpty()) {
                activeBleWrite = null
                mainHandler.post { current.result.success(null) }
            }
            pumpNextBleChunkLocked()
        }
    }

    private fun failAllQueuedBleWritesLocked(code: String, message: String) {
        chunkAckTimeoutRunnable?.let { mainHandler.removeCallbacks(it) }
        chunkAckTimeoutRunnable = null
        activeBleWrite?.let { active ->
            mainHandler.post { active.result.error(code, message, null) }
        }
        activeBleWrite = null
        while (bleWriteQueue.isNotEmpty()) {
            val item = bleWriteQueue.pollFirst()
            if (item != null) {
                mainHandler.post { item.result.error(code, message, null) }
            }
        }
    }

    @SuppressLint("MissingPermission")
    fun disconnectInternal(emitDisconnected: Boolean = true) {
        // Önce nesil sayacını artırarak eski SPP okuma/bağlanma iş parçacıklarını geçersiz kıl
        sppConnectionGen.incrementAndGet()
        val oldConnecting: BluetoothSocket?
        val oldInput: InputStream?
        val oldOutput: OutputStream?
        val oldSocket: BluetoothSocket?
        synchronized(sppLock) {
            oldConnecting = connectingSppSocket
            oldInput = sppInput
            oldOutput = sppOutput
            oldSocket = sppSocket
            connectingSppSocket = null
            sppInput = null
            sppOutput = null
            sppSocket = null
        }
        try {
            oldConnecting?.close()
        } catch (_: Exception) {
        }
        try {
            oldInput?.close()
        } catch (_: Exception) {
        }
        try {
            oldOutput?.close()
        } catch (_: Exception) {
        }
        try {
            oldSocket?.close()
        } catch (_: Exception) {
        }

        pendingBleTimeoutRunnable?.let { mainHandler.removeCallbacks(it) }
        pendingBleTimeoutRunnable = null
        pendingMtuTimeoutRunnable?.let { mainHandler.removeCallbacks(it) }
        pendingMtuTimeoutRunnable = null

        val pendingConn = pendingConnectResult.getAndSet(null)
        if (pendingConn != null) {
            mainHandler.post {
                pendingConn.error("BLE_DISCONNECTED", "BLE bağlantı el sıkışması iptal edildi.", null)
            }
        }

        val gattToClose: BluetoothGatt?
        synchronized(gattWriteLock) {
            failAllQueuedBleWritesLocked("BLE_DISCONNECTED", "BLE bağlantısı kapatıldı.")
            gattToClose = bleGatt
            bleGatt = null
            bleWriteChar = null
        }

        negotiatedBlePayloadSize = 20
        if (gattToClose != null) {
            try {
                gattToClose.disconnect()
                gattToClose.close()
            } catch (_: Exception) {
            }
        }
        if (emitDisconnected) {
            emitState("disconnected")
        }
    }

    fun dispose() {
        disconnectInternal()
        pendingPermissionResult?.success(false)
        pendingPermissionResult = null
        pendingFilePickResult?.success(null)
        pendingFilePickResult = null
        methodChannel.setMethodCallHandler(null)
        rxChannel.setStreamHandler(null)
        stateChannel.setStreamHandler(null)
    }

    private fun emitState(state: String) {
        mainHandler.post { stateSink?.success(state) }
    }
}
