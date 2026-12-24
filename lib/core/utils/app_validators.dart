// Validadores reutilizables para formularios de toda la aplicación
abstract final class AppValidators {
  static String? requiredText(String? value, [String message = 'Campo requerido']) =>
      (value ?? '').trim().isEmpty ? message : null;

  static String? clabeOrCard(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return null;
    if (!RegExp(r'^\d+$').hasMatch(trimmed)) return 'Ingresa solo números sin espacios';
    if (trimmed.length != 16 && trimmed.length != 18) {
      return 'Usa 16 dígitos (tarjeta) o 18 dígitos (CLABE)';
    }
    return null;
  }

  static String? nonNegativeInt(String? value, {bool required = false, String requiredMessage = 'Requerido', String message = 'Ingresa un número válido mayor o igual a 0'}) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return required ? requiredMessage : null;
    final parsed = int.tryParse(trimmed);
    return parsed == null || parsed < 0 ? message : null;
  }

  static String? positiveInt(String? value, {String requiredMessage = 'Requerido', String message = 'Debe ser un número mayor a 0'}) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return requiredMessage;
    final parsed = int.tryParse(trimmed);
    return parsed == null || parsed <= 0 ? message : null;
  }

  static String? positiveNumber(String? value, {String requiredMessage = 'Requerido', String message = 'Mayor a 0'}) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return requiredMessage;
    final parsed = double.tryParse(trimmed);
    return parsed == null || parsed <= 0 ? message : null;
  }

  static String? nonNegativeNumber(String? value, {String message = 'No puede ser negativo'}) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return null;
    final parsed = double.tryParse(trimmed);
    return parsed == null || parsed < 0 ? message : null;
  }

  static String? percentRange(String? value, {String message = 'Entre 0 y 100'}) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return null;
    final parsed = double.tryParse(trimmed);
    return parsed == null || parsed < 0 || parsed > 100 ? message : null;
  }
}
