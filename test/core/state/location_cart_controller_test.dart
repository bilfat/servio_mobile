import 'package:flutter_test/flutter_test.dart';
import 'package:servio_mobile/core/constants/app_constants.dart';
import 'package:servio_mobile/core/constants/indonesia_regions_mock.dart';
import 'package:servio_mobile/core/state/cart_controller.dart';
import 'package:servio_mobile/core/state/location_controller.dart';
import 'package:servio_mobile/features/location/models/saved_address.dart';
import '../../fixtures/test_seeded_controllers.dart';

void main() {
  group('IndonesiaRegionsMock', () {
    test('provides official cities and cascading region hierarchy', () {
      expect(
        AppConstants.officialCities.any((c) => c.code == 'JKT-BARAT'),
        isTrue,
      );
      expect(
        IndonesiaRegionsMock.officialCities.any((c) => c.code == 'JKT-SELATAN'),
        isTrue,
      );

      final provinces = IndonesiaRegionsMock.provinceNames;
      expect(provinces, contains('DKI Jakarta'));

      final cities = IndonesiaRegionsMock.citiesForProvince('DKI Jakarta');
      expect(cities.any((c) => c.name == 'Jakarta Selatan'), isTrue);

      final districts = IndonesiaRegionsMock.districtsForCity(
        'DKI Jakarta',
        'Jakarta Selatan',
      );
      expect(districts, isNotEmpty);

      final villages = IndonesiaRegionsMock.villagesForDistrict(
        'DKI Jakarta',
        'Jakarta Selatan',
        districts.first.name,
      );
      expect(villages, isNotEmpty);
      expect(villages.first.postalCode, isNotEmpty);
    });
  });

  group('LocationController', () {
    test('starts cleanly empty by default and seeded fixture updates active location across actions', () {
      final clean = LocationController();
      addTearDown(clean.dispose);
      expect(clean.savedAddresses, isEmpty);

      final controller = createSeededLocationController();
      addTearDown(controller.dispose);

      var notifyCount = 0;
      controller.addListener(() => notifyCount++);

      expect(controller.savedAddresses.length, greaterThanOrEqualTo(2));
      expect(
        controller.savedAddresses.any((a) => a.city == 'Jakarta Selatan'),
        isTrue,
      );
      expect(
        controller.savedAddresses.any((a) => a.city == 'Jakarta Barat'),
        isTrue,
      );
      expect(controller.activeLocation.label, isNotEmpty);

      controller.detectMockGps();
      expect(controller.isGpsActive, isTrue);
      expect(controller.activeLocation.isGpsActive, isTrue);
      expect(notifyCount, 1);

      final jakartaBarat = controller.savedAddresses.firstWhere(
        (a) => a.city == 'Jakarta Barat',
      );
      controller.selectAddress(jakartaBarat);
      expect(controller.isGpsActive, isFalse);
      expect(controller.activeLocation.cityCode, 'JKT-BARAT');
      expect(controller.activeLocation.latitude, jakartaBarat.latitude);
      expect(notifyCount, 2);

      controller.selectCityCode('BANDUNG', 'Bandung');
      expect(controller.activeLocation.cityCode, 'BANDUNG');
      expect(controller.activeLocation.label, 'Bandung');
      expect(controller.isGpsActive, isFalse);
      expect(notifyCount, 3);

      const newAddress = SavedAddress(
        id: 'addr-custom-1',
        label: 'Apartemen',
        recipientName: 'Budi Santoso',
        phone: '081234567890',
        province: 'DKI Jakarta',
        city: 'Jakarta Pusat',
        district: 'Menteng',
        village: 'Menteng',
        postalCode: '10310',
        streetAddress: 'Jl. Teuku Umar No. 12',
        rtRw: '002/004',
        landmark: 'Dekat Taman Suropati',
        latitude: -6.1944,
        longitude: 106.8318,
        isDefault: true,
      );
      controller.addAddress(newAddress);
      expect(
        controller.savedAddresses.where((a) => a.isDefault).single.id,
        'addr-custom-1',
      );
      expect(controller.activeLocation.cityCode, 'JKT-PUSAT');
    });
  });

  group('CartController', () {
    test('merges duplicate product+variant items clamped at stock and computes totals', () {
      final cart = CartController();
      addTearDown(cart.dispose);

      var notifyCount = 0;
      cart.addListener(() => notifyCount++);

      expect(cart.items, isEmpty);
      expect(cart.totalItemCount, 0);

      cart.addItem(
        productId: 'prd-1',
        variantId: 'var-a',
        title: 'Kapasitor AC 30uF',
        variantName: '30uF Original',
        merchantId: 'mrc-1',
        merchantName: 'Toko Dingin Jaya',
        unitPrice: 65000,
        stock: 3,
        quantity: 2,
      );
      expect(cart.items.length, 1);
      expect(cart.totalItemCount, 2);
      expect(cart.selectedSubtotal, 130000);
      expect(notifyCount, 1);

      // Adding same productId + variantId merges and clamps to stock (3)
      cart.addItem(
        productId: 'prd-1',
        variantId: 'var-a',
        title: 'Kapasitor AC 30uF',
        variantName: '30uF Original',
        merchantId: 'mrc-1',
        merchantName: 'Toko Dingin Jaya',
        unitPrice: 65000,
        stock: 3,
        quantity: 5,
      );
      expect(cart.items.length, 1);
      expect(cart.items.first.quantity, 3);
      expect(cart.totalItemCount, 3);

      // Adding different variant creates second line item
      cart.addItem(
        productId: 'prd-1',
        variantId: 'var-b',
        title: 'Kapasitor AC 30uF',
        variantName: '45uF Heavy Duty',
        merchantId: 'mrc-1',
        merchantName: 'Toko Dingin Jaya',
        unitPrice: 85000,
        stock: 5,
        quantity: 1,
      );
      expect(cart.items.length, 2);
      expect(cart.totalItemCount, 4);
      expect(cart.selectedSubtotal, 3 * 65000 + 85000);

      cart.updateQuantity('prd-1', 'var-a', 1);
      expect(cart.totalItemCount, 2);

      cart.updateQuantity('prd-1', 'var-a', 0);
      expect(cart.items.length, 1);
      expect(cart.items.first.variantId, 'var-b');

      cart.removeItem('prd-1', 'var-b');
      expect(cart.items, isEmpty);

      cart.addItem(
        productId: 'prd-2',
        variantId: 'var-1',
        title: 'Freon R32',
        variantName: 'Kaleng 1kg',
        merchantId: 'mrc-1',
        merchantName: 'Toko Dingin Jaya',
        unitPrice: 120000,
        stock: 4,
      );
      expect(cart.totalItemCount, 1);
      cart.clear();
      expect(cart.items, isEmpty);
      expect(cart.totalItemCount, 0);
    });
  });
}
