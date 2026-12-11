import 'package:flutter_test/flutter_test.dart';
import 'package:servio_mobile/core/network/api_config.dart';
import 'package:servio_mobile/shared/widgets/servio_photo_preview_art.dart';

void main() {
  group('ServioPhotoPreviewArt.resolveNetworkUrl', () {
    test('routes chat-media and chat_media relative paths to chat service origin (:8009)', () {
      final chatOrigin = ApiConfig.resolveServiceOrigin(ApiConfig.chatBaseUrl);
      expect(
        ServioPhotoPreviewArt.resolveNetworkUrl('/storage/chat-media/2026/photo.jpg'),
        '$chatOrigin/storage/chat-media/2026/photo.jpg',
      );
      expect(
        ServioPhotoPreviewArt.resolveNetworkUrl('/storage/chat_media/2026/photo.png'),
        '$chatOrigin/storage/chat_media/2026/photo.png',
      );
      expect(
        ServioPhotoPreviewArt.resolveNetworkUrl('/storage/chat/room-1/img.jpg'),
        '$chatOrigin/storage/chat/room-1/img.jpg',
      );
    });

    test('routes avatars to identity origin (:8001) and worker_media to orderJasa origin (:8007)', () {
      final identityOrigin = ApiConfig.resolveServiceOrigin(ApiConfig.identityBaseUrl);
      final orderJasaOrigin = ApiConfig.resolveServiceOrigin(ApiConfig.orderJasaBaseUrl);
      expect(
        ServioPhotoPreviewArt.resolveNetworkUrl('/storage/avatars/u1.jpg'),
        '$identityOrigin/storage/avatars/u1.jpg',
      );
      expect(
        ServioPhotoPreviewArt.resolveNetworkUrl('/storage/worker_media/done.jpg'),
        '$orderJasaOrigin/storage/worker_media/done.jpg',
      );
    });
  });
}
