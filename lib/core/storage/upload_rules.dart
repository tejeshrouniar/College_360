/// Free-tier (1 GB) safe upload rules matching Supabase bucket caps in `0008`.
abstract final class UploadRules {
  static const int maxAvatarBytes = 2 * 1024 * 1024; // 2 MB
  static const int maxReceiptBytes = 2 * 1024 * 1024; // 2 MB
  static const int maxNoticeBytes = 5 * 1024 * 1024; // 5 MB
  static const int maxAssignmentBytes = 10 * 1024 * 1024; // 10 MB
  static const int maxStudyMaterialBytes = 10 * 1024 * 1024; // 10 MB
  static const int semesterRetentionDays = 180;

  static const Set<String> imageExts = {'jpg', 'jpeg', 'png', 'webp'};
  static const Set<String> documentExts = {'pdf', 'ppt', 'pptx', ...imageExts};

  /// Returns `null` if valid, or a user-friendly error message otherwise.
  static String? validate({
    required String bucket,
    required String fileName,
    required int sizeBytes,
  }) {
    final ext = fileName.contains('.')
        ? fileName.split('.').last.trim().toLowerCase()
        : '';

    final (maxBytes, allowed, label) = switch (bucket) {
      'avatars' => (maxAvatarBytes, imageExts, '2 MB image'),
      'receipts' => (maxReceiptBytes, {'pdf', ...imageExts}, '2 MB PDF/image'),
      'notices' => (maxNoticeBytes, {'pdf', ...imageExts}, '5 MB PDF/image'),
      'assignments' => (maxAssignmentBytes, documentExts, '10 MB PDF/PPT/image'),
      'study-materials' => (
          maxStudyMaterialBytes,
          documentExts,
          '10 MB PDF/PPT/image',
        ),
      _ => (maxNoticeBytes, documentExts, '5 MB file'),
    };

    if (!allowed.contains(ext)) {
      return 'Unsupported file type ".$ext". Allowed for $bucket: ${allowed.join(', ')}.';
    }
    if (sizeBytes <= 0) {
      return 'File appears to be empty.';
    }
    if (sizeBytes > maxBytes) {
      final mb = (sizeBytes / (1024 * 1024)).toStringAsFixed(1);
      return 'File is $mb MB, which exceeds the $label limit on the free plan.';
    }
    return null;
  }
}
