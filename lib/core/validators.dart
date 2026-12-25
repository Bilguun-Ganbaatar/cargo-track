class Validators {
  static String normalizeTrack(String value) => value.trim().toUpperCase();
  static String? trackCode(String? value) =>
      RegExp(r'^[A-Z0-9]{8,20}$').hasMatch(normalizeTrack(value ?? ''))
      ? null
      : 'Трак код 8–20 үсэг, тоо байна';
  static String? phone(String? value) =>
      RegExp(r'^[6-9][0-9]{7}$').hasMatch(value?.trim() ?? '')
      ? null
      : 'Утасны дугаар буруу байна';
  static String? password(String? value) =>
      (value ?? '').length >= 6 ? null : 'Хамгийн багадаа 6 тэмдэгт';
  static String? requiredText(String? value) =>
      (value ?? '').trim().isNotEmpty ? null : 'Мэдээллээ оруулна уу';
}
