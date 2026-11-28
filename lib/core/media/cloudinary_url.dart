/// Inserts a Cloudinary fill transformation after `/upload/`.
/// Returns [url] unchanged when it is not a Cloudinary delivery URL.
/// Use 800x450 for detail headers and 160x160 for thumbnails.
String cloudinaryTransform(String url, {required int w, required int h}) {
  const marker = '/upload/';
  final i = url.indexOf(marker);
  if (i < 0) return url;
  final cut = i + marker.length;
  return '${url.substring(0, cut)}c_fill,w_$w,h_$h,g_auto,q_auto,f_auto/'
      '${url.substring(cut)}';
}
