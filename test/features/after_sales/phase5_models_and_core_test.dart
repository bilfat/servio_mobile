import 'package:flutter_test/flutter_test.dart';
import 'package:servio_mobile/data/mock/mock_account_features.dart';
import 'package:servio_mobile/data/mock/mock_after_sales.dart';
import '../../fixtures/mock_chat_conversations.dart';
import '../../fixtures/mock_notifications.dart';
import '../../fixtures/test_after_sales.dart';
import '../../fixtures/test_seeded_controllers.dart';
import 'package:servio_mobile/features/account/models/account_feature_models.dart';
import 'package:servio_mobile/features/after_sales/models/after_sales_models.dart';
import 'package:servio_mobile/features/chat/models/chat_models.dart';
import 'package:servio_mobile/features/notifications/models/notification_models.dart';

void main() {
  test('LocationController supports setDefaultAddress and removeAddress with fallback default promotion', () {
    final location = createSeededLocationController();
    addTearDown(location.dispose);

    expect(location.savedAddresses.length, 2);
    expect(location.savedAddresses.first.isDefault, isTrue);

    // Promote second address to default
    location.setDefaultAddress('addr-jakbar-2');
    expect(
      location.savedAddresses.firstWhere((a) => a.id == 'addr-jakbar-2').isDefault,
      isTrue,
    );
    expect(
      location.savedAddresses.firstWhere((a) => a.id == 'addr-jaksel-1').isDefault,
      isFalse,
    );

    // Delete current default -> promotes remaining address to default
    final removed = location.removeAddress('addr-jakbar-2');
    expect(removed, isTrue);
    expect(location.savedAddresses.length, 1);
    expect(location.savedAddresses.first.isDefault, isTrue);

    // Prevent deleting the last remaining address
    expect(location.removeAddress('addr-jaksel-1'), isFalse);
  });

  test('Phase 5 mock repositories populate valid Indonesian domain models', () {
    final notifs = MockNotifications.createInitialNotifications();
    expect(notifs.any((n) => n.category == NotificationCategory.orderUpdate), isTrue);
    expect(notifs.any((n) => n.category == NotificationCategory.warrantySpay), isTrue);
    expect(notifs.any((n) => n.category == NotificationCategory.maintenancePromo), isTrue);

    final convs = MockChatConversations.createInitialConversations();
    expect(convs.length, greaterThanOrEqualTo(3));
    expect(ChatContextType.values.length, 6);

    final warranties = TestAfterSales.createInitialWarranties();
    final cases = TestAfterSales.createInitialCases();
    final returns = TestAfterSales.createInitialReturns();
    final disputes = MockAfterSales.createInitialDisputes();
    final reviews = TestAfterSales.createInitialReviews();
    expect(warranties.isNotEmpty, isTrue);
    expect(warranties.first.category, AfterSalesCategory.service);
    expect(cases.any((c) => c.isSlaOverdue), isTrue);
    expect(returns.isNotEmpty, isTrue);
    expect(disputes.first.messages.length, greaterThanOrEqualTo(3));
    expect(reviews.any((r) => r.isSubmitted), isTrue);

    final plans = MockAccountFeatures.createInitialMaintenancePlans();
    final loyalty = MockAccountFeatures.createInitialLoyaltyWallet();
    final faqs = MockAccountFeatures.createFaqItems();
    expect(plans.any((p) => p.status == MaintenanceStatus.overdue), isTrue);
    expect(loyalty.tier, LoyaltyTier.gold);
    expect(faqs.length, greaterThanOrEqualTo(12));
  });
}
