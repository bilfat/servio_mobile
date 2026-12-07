import 'package:servio_mobile/core/constants/indonesia_regions_mock.dart';
import 'package:servio_mobile/core/state/location_controller.dart';
import 'package:servio_mobile/data/mock/mock_services.dart';
import 'package:servio_mobile/features/bookings/models/booking_wizard_state.dart';
import 'package:servio_mobile/features/discovery/controllers/discovery_catalog_controller.dart';
import 'package:servio_mobile/features/location/models/saved_address.dart';
import 'package:servio_mobile/features/service_orders/controllers/service_order_controller.dart';

/// Builds initial prefilled [BookingWizardState] from route params, rebook order, and active location.
class BookingWizardPrefill {
  const BookingWizardPrefill._();

  static BookingWizardState build({
    required ServiceOrderController orderController,
    required LocationController locationController,
    DiscoveryCatalogController? catalogController,
    String? serviceId,
    String? providerId,
    String? cityCode,
    String? rebookOrderId,
  }) {
    String? resolvedServiceId = serviceId;
    String? resolvedProviderId = providerId;
    var brand = '';
    var issue = '';

    final active = locationController.activeLocation;
    SavedAddress? matchedAddress;
    for (final addr in locationController.savedAddresses) {
      if (addr.id == active.selectedAddressId) {
        matchedAddress = addr;
        break;
      }
    }

    var street = matchedAddress?.streetAddress ?? '';
    var notes = matchedAddress?.landmark ?? '';
    var resolvedCityCode = active.cityCode;
    var cityLabel =
        matchedAddress?.city ??
        IndonesiaRegionsMock.findCityByCode(active.cityCode)?.label ??
        active.label;
    var lat = active.latitude;
    var lng = active.longitude;
    String? addressId = matchedAddress?.id;

    if (rebookOrderId != null && rebookOrderId.trim().isNotEmpty) {
      final rebookOrder = orderController.findOrderById(rebookOrderId);
      if (rebookOrder != null) {
        resolvedServiceId ??= rebookOrder.serviceId;
        resolvedProviderId ??= rebookOrder.providerId;
        brand = rebookOrder.brand;
        issue = rebookOrder.issueDetails;
        street = rebookOrder.addressStreet;
        notes = rebookOrder.addressNotes;
        resolvedCityCode = rebookOrder.cityCode;
        cityLabel = rebookOrder.cityLabel;
        if (rebookOrder.cityCode != active.cityCode) {
          addressId = null;
          final rebookCity = IndonesiaRegionsMock.findCityByCode(
            resolvedCityCode,
          );
          if (rebookCity != null) {
            lat = rebookCity.latitude;
            lng = rebookCity.longitude;
          }
        }
      }
    }

    if (resolvedServiceId == null && resolvedProviderId != null) {
      if (catalogController != null && catalogController.useRemoteApi) {
        final byProvider = catalogController.services
            .where((s) => s.providerId == resolvedProviderId)
            .toList(growable: false);
        if (byProvider.isNotEmpty) {
          resolvedServiceId = byProvider.first.id;
        }
      } else {
        final byProvider = MockServices.byProvider(resolvedProviderId);
        if (byProvider.isNotEmpty) {
          resolvedServiceId = byProvider.first.id;
        }
      }
    }

    if (cityCode != null && cityCode.trim().isNotEmpty) {
      final city = IndonesiaRegionsMock.findCityByCode(cityCode);
      if (city != null) {
        if (city.code != active.cityCode) {
          addressId = null;
        }
        resolvedCityCode = city.code;
        cityLabel = city.label;
        lat = city.latitude;
        lng = city.longitude;
      }
    }

    final useCatalog =
        catalogController != null && catalogController.useRemoteApi;

    return BookingWizardState.initial(
      serviceId: resolvedServiceId,
      providerId: resolvedProviderId,
      catalogServices: useCatalog ? catalogController.services : null,
      catalogProviders: useCatalog ? catalogController.providers : null,
      selectedAddressId: addressId,
      street: street,
      notes: notes,
      cityCode: resolvedCityCode,
      cityLabel: cityLabel,
      latitude: lat,
      longitude: lng,
      brand: brand,
      issueDetails: issue,
    );
  }
}
