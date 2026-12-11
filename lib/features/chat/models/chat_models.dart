/// Inbox filter tabs matching `06` Section 1.1 (`CUST-23`).
enum ChatInboxFilter {
  all,
  order,
  catalog,
  warranty;

  String get labelId => switch (this) {
    all => 'Semua',
    order => 'Pesanan',
    catalog => 'Katalog',
    warranty => 'Garansi',
  };
}

/// Role badge rendered in Chat Inbox & Room Header (`CUST-23` / `WORK-04`).
enum ChatPartnerRole {
  technician,
  provider,
  merchant,
  customer;

  String get labelId => switch (this) {
    technician => 'Teknisi Lapangan',
    provider => 'Provider Jasa',
    merchant => 'Merchant Toko',
    customer => 'Pelanggan',
  };
}

/// Six interactive context card categories shared across Customer & Worker chat.
enum ChatContextType {
  catalogBarang,
  catalogJasa,
  orderBarang,
  orderJasa,
  warrantyBarang,
  warrantyJasa;

  String get code => switch (this) {
    catalogBarang => 'catalog_barang',
    catalogJasa => 'catalog_jasa',
    orderBarang => 'order_barang',
    orderJasa => 'order_jasa',
    warrantyBarang => 'warranty_barang',
    warrantyJasa => 'warranty_jasa',
  };

  String get badgeLabel => switch (this) {
    catalogBarang => 'Produk Sparepart',
    catalogJasa => 'Layanan Jasa',
    orderBarang => 'Order Barang 05A',
    orderJasa => 'Order Jasa 05B',
    warrantyBarang => 'Garansi Produk',
    warrantyJasa => 'Garansi Jasa',
  };

  ChatInboxFilter get categoryFilter => switch (this) {
    catalogBarang || catalogJasa => ChatInboxFilter.catalog,
    orderBarang || orderJasa => ChatInboxFilter.order,
    warrantyBarang || warrantyJasa => ChatInboxFilter.warranty,
  };

  String get defaultSummary => switch (this) {
    catalogBarang => 'Produk Resmi · Siap Kirim Hari Ini',
    catalogJasa => 'Mitra Resmi · Garansi Pengerjaan 30 Hari',
    orderBarang =>
      'Ringkasan: Pengiriman Kurir Toko · Pembayaran Terverifikasi',
    orderJasa => 'Ringkasan: Kunjungan Teknisi Lapangan · Garansi Dingin',
    warrantyBarang =>
      'Ringkasan: Garansi Suku Cadang Asli · Perlindungan 100%',
    warrantyJasa => 'Ringkasan: Garansi Dingin 20–30 Hari · Layanan Prioritas',
  };

  String get defaultCtaLabel => switch (this) {
    catalogBarang => 'Buka Halaman Produk',
    catalogJasa => 'Buka Halaman Layanan',
    orderBarang || orderJasa => 'Lihat Detail Pesanan',
    warrantyBarang => 'Lihat Kartu Garansi',
    warrantyJasa => 'Lihat Garansi Servis',
  };

  String get defaultIntroMessage => switch (this) {
    catalogBarang => 'Halo, saya ingin menanyakan detail suku cadang ini.',
    catalogJasa => 'Halo, mohon konfirmasi jadwal untuk layanan servis ini.',
    orderBarang => 'Halo, mohon update status pesanan barang terkait.',
    orderJasa => 'Halo, berikut koordinasi terkait kunjungan order servis.',
    warrantyBarang => 'Halo, saya ingin konfirmasi klaim garansi produk ini.',
    warrantyJasa => 'Halo, koordinasi terkait klaim garansi pengerjaan jasa.',
  };

  static ChatContextType fromCode(String? raw) {
    final normalized = raw?.trim().toLowerCase() ?? '';
    return switch (normalized) {
      'catalog_barang' => catalogBarang,
      'catalog_jasa' => catalogJasa,
      'order_barang' => orderBarang,
      'warranty_barang' => warrantyBarang,
      'warranty_jasa' => warrantyJasa,
      _ => orderJasa,
    };
  }
}

/// Message delivery lifecycle: `pending` (clock) -> `sent` (✓) -> `delivered` (✓✓) -> `read` (✓✓ green).
enum ChatDeliveryStatus { pending, sent, delivered, read }

/// Attached interactive context payload inside floating bar or message bubble.
class ChatContextPayload {
  const ChatContextPayload({
    required this.type,
    required this.targetId,
    required this.title,
    required this.subtitle,
    required this.targetRoute,
    this.priceLabel,
    this.statusLabel,
    this.thumbnailUrl,
  });

  final ChatContextType type;
  final String targetId;
  final String title;
  final String subtitle;
  final String targetRoute;
  final String? priceLabel;
  final String? statusLabel;
  final String? thumbnailUrl;
}

/// Single chat message inside a conversation thread.
class ChatMessageItem {
  const ChatMessageItem({
    required this.id,
    required this.conversationId,
    required this.isFromMe,
    required this.senderName,
    this.text,
    this.imageAssetOrLabel,
    this.contextPayload,
    required this.timeLabel,
    this.status = ChatDeliveryStatus.sent,
  });

  final String id;
  final String conversationId;
  final bool isFromMe;
  final String senderName;
  final String? text;
  final String? imageAssetOrLabel;
  final ChatContextPayload? contextPayload;
  final String timeLabel;
  final ChatDeliveryStatus status;

  ChatMessageItem copyWith({ChatDeliveryStatus? status}) {
    return ChatMessageItem(
      id: id,
      conversationId: conversationId,
      isFromMe: isFromMe,
      senderName: senderName,
      text: text,
      imageAssetOrLabel: imageAssetOrLabel,
      contextPayload: contextPayload,
      timeLabel: timeLabel,
      status: status ?? this.status,
    );
  }
}

/// Conversation thread model for both Customer (`/chat`) and Worker (`/worker/chat`).
class ChatConversationModel {
  const ChatConversationModel({
    required this.id,
    required this.partnerId,
    required this.partnerName,
    required this.partnerRole,
    this.organizationName,
    required this.category,
    required this.isOnline,
    required this.lastMessagePreview,
    required this.lastTimeLabel,
    this.unreadCount = 0,
    this.pendingContext,
    this.messages = const <ChatMessageItem>[],
  });

  final String id;
  final String partnerId;
  final String partnerName;
  final ChatPartnerRole partnerRole;
  final String? organizationName;
  final ChatInboxFilter category;
  final bool isOnline;
  final String lastMessagePreview;
  final String lastTimeLabel;
  final int unreadCount;
  final ChatContextPayload? pendingContext;
  final List<ChatMessageItem> messages;

  ChatConversationModel copyWith({
    String? lastMessagePreview,
    String? lastTimeLabel,
    int? unreadCount,
    ChatContextPayload? pendingContext,
    bool clearPendingContext = false,
    List<ChatMessageItem>? messages,
  }) {
    return ChatConversationModel(
      id: id,
      partnerId: partnerId,
      partnerName: partnerName,
      partnerRole: partnerRole,
      organizationName: organizationName,
      category: category,
      isOnline: isOnline,
      lastMessagePreview: lastMessagePreview ?? this.lastMessagePreview,
      lastTimeLabel: lastTimeLabel ?? this.lastTimeLabel,
      unreadCount: unreadCount ?? this.unreadCount,
      pendingContext: clearPendingContext
          ? null
          : (pendingContext ?? this.pendingContext),
      messages: messages ?? this.messages,
    );
  }
}
