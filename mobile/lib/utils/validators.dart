class Validators {
  static String? name(String? value) {
    if (value == null || value.trim().length < 2) {
      return 'Ingresa tu nombre (mínimo 2 letras)';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return 'Ingresa tu correo';
    final valid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim());
    return valid ? null : 'El correo no es válido';
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Ingresa tu contraseña';
    if (value.length < 6) return 'Mínimo 6 caracteres';
    return null;
  }

  static String? cardNumber(String? value) {
    final digits = (value ?? '').replaceAll(' ', '');
    if (digits.isEmpty) return 'Ingresa el número de tarjeta';
    if (!RegExp(r'^\d{13,19}$').hasMatch(digits)) {
      return 'Debe tener entre 13 y 19 dígitos';
    }
    return null;
  }
}
