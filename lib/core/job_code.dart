/// Job codes (spec §2 rule 3): 6 characters from `ABCDEFGHJKMNPQRSTUVWXYZ23456789` (no 0/O/1/I/L), shown as
/// `R7Q 4K2`. Typing one ignores case and spaces. The ticket QR encodes `benchbell:R7Q4K2`.
abstract final class JobCode {
  static const length = 6;
  static const alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  static const qrPrefix = 'benchbell:';

  /// "r7q 4k2" → "R7Q4K2". Keeps only letters and digits the codes can have, at most 6.
  static String normalize(String raw) {
    final upper = raw.toUpperCase();
    final out = StringBuffer();
    for (final ch in upper.split('')) {
      if (alphabet.contains(ch)) out.write(ch);
      if (out.length == length) break;
    }
    return out.toString();
  }

  static bool isComplete(String code) => code.length == length && normalize(code) == code;

  /// "R7Q4K2" → "R7Q 4K2".
  static String format(String code) => code.length == length ? '${code.substring(0, 3)} ${code.substring(3)}' : code;

  /// What the ticket's QR holds.
  static String qrPayload(String code) => '$qrPrefix$code';

  /// The code inside a scanned QR, or null when the QR isn't a Benchbell ticket.
  static String? fromQr(String? raw) {
    if (raw == null) return null;
    final text = raw.trim();
    if (!text.toLowerCase().startsWith(qrPrefix)) return null;
    final code = text.substring(qrPrefix.length).trim().toUpperCase();
    return isComplete(code) ? code : null;
  }
}
