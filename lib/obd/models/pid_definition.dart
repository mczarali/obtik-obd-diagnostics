/// Bir OBD-II PID tanımı ve güvenli formül değerlendiricisi.
class PidDefinition {
  const PidDefinition({
    required this.mode,
    required this.pidHex,
    required this.nameTurkish,
    required this.unit,
    required this.minBytes,
    required this.formula,
    this.minRange = 0,
    this.maxRange = 100,
    this.decimals = 1,
  });

  final int mode;
  final String pidHex;
  final String nameTurkish;
  final String unit;
  final int minBytes;
  final String formula;
  final double minRange;
  final double maxRange;
  final int decimals;

  String get commandHex =>
      '${mode.toRadixString(16).padLeft(2, '0').toUpperCase()}${pidHex.toUpperCase()}';

  double evaluate(List<int> dataBytes) {
    if (dataBytes.length < minBytes) {
      throw FormatException(
        '$commandHex için en az $minBytes bayt gerekli, ${dataBytes.length} bayt geldi.',
      );
    }
    return PidFormulaEvaluator.evaluate(formula, dataBytes);
  }
}

/// A, B, C, D bayt değişkenleri üzerinde çalışan deterministik matematiksel formül ayrıştırıcısı.
/// Güvenlik ve hız gereği çalışma zamanında kod derlemesi veya eval kullanmaz.
class PidFormulaEvaluator {
  PidFormulaEvaluator._(this._expr, this._bytes);

  final String _expr;
  final List<int> _bytes;
  int _pos = 0;

  static double evaluate(String expression, List<int> bytes) {
    final cleaned = expression.replaceAll(' ', '');
    if (cleaned.isEmpty) {
      throw const FormatException('Boş PID formülü.');
    }
    final parser = PidFormulaEvaluator._(cleaned, bytes);
    final value = parser._parseExpression();
    if (parser._pos < cleaned.length) {
      throw FormatException(
        'Beklenmeyen karakter: "${cleaned[parser._pos]}" (konum: ${parser._pos})',
      );
    }
    return value;
  }

  double _parseExpression() {
    var result = _parseTerm();
    while (_pos < _expr.length) {
      final ch = _expr[_pos];
      if (ch == '+') {
        _pos++;
        result += _parseTerm();
      } else if (ch == '-') {
        _pos++;
        result -= _parseTerm();
      } else {
        break;
      }
    }
    return result;
  }

  double _parseTerm() {
    var result = _parseFactor();
    while (_pos < _expr.length) {
      final ch = _expr[_pos];
      if (ch == '*') {
        _pos++;
        result *= _parseFactor();
      } else if (ch == '/') {
        _pos++;
        final divisor = _parseFactor();
        if (divisor == 0) return 0.0;
        result /= divisor;
      } else {
        break;
      }
    }
    return result;
  }

  double _parseFactor() {
    if (_pos >= _expr.length) {
      throw const FormatException('Eksik formül terimi.');
    }
    final ch = _expr[_pos];
    if (ch == '-') {
      _pos++;
      return -_parseFactor();
    }
    if (ch == '+') {
      _pos++;
      return _parseFactor();
    }
    if (ch == '(') {
      _pos++;
      final inner = _parseExpression();
      if (_pos >= _expr.length || _expr[_pos] != ')') {
        throw const FormatException('Kapatılmamış parantez.');
      }
      _pos++;
      return inner;
    }

    final upper = ch.toUpperCase();
    if (upper == 'A' || upper == 'B' || upper == 'C' || upper == 'D') {
      _pos++;
      final idx = upper.codeUnitAt(0) - 'A'.codeUnitAt(0);
      if (idx >= _bytes.length) {
        throw FormatException('$upper baytı mevcut değil.');
      }
      return _bytes[idx].toDouble();
    }

    final start = _pos;
    while (_pos < _expr.length &&
        (_isDigit(_expr[_pos]) || _expr[_pos] == '.')) {
      _pos++;
    }
    if (start == _pos) {
      throw FormatException('Geçersiz ifade: "${_expr.substring(_pos)}"');
    }
    return double.parse(_expr.substring(start, _pos));
  }

  bool _isDigit(String c) {
    final code = c.codeUnitAt(0);
    return code >= 48 && code <= 57;
  }
}
