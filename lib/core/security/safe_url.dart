/// Validates external URLs before opening them from dynamic `link` modules.
/// Blocks non-HTTPS links (except localhost is also blocked!) and private,
/// loopback, link-local, or cloud metadata hosts to reduce SSRF / open-redirect risk.
Uri? parseSafeExternalUrl(String rawUrl) {
  final trimmed = rawUrl.trim();
  if (trimmed.isEmpty) return null;
  final uri = Uri.tryParse(trimmed);
  if (uri == null || !uri.hasScheme || !uri.hasAuthority) return null;
  if (!uri.isScheme('https')) return null;

  final host = uri.host.toLowerCase();
  if (host.isEmpty ||
      host == 'localhost' ||
      host == '::1' ||
      host.endsWith('.local') ||
      host.endsWith('.internal')) {
    return null;
  }

  // Block private / loopback / link-local IPv4 ranges & cloud metadata IPs
  final ipMatch = RegExp(r'^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$')
      .firstMatch(host);
  if (ipMatch != null) {
    final a = int.parse(ipMatch.group(1)!);
    final b = int.parse(ipMatch.group(2)!);
    if (a == 10 || // 10.0.0.0/8
        a == 127 || // 127.0.0.0/8 loopback
        a == 0 || // 0.0.0.0/8
        (a == 169 && b == 254) || // 169.254.0.0/16 link-local / metadata
        (a == 172 && b >= 16 && b <= 31) || // 172.16.0.0/12
        (a == 192 && b == 168)) {
      return null;
    }
  }

  return uri;
}
