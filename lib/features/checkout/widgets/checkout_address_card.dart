import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/constants/indonesia_regions_mock.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/form_validators.dart';
import '../../../features/location/models/saved_address.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';

/// Resolved 9-field recipient & address payload returned by [CheckoutAddressCard.showRecipientEditor].
class CheckoutRecipientDetails {
  const CheckoutRecipientDetails({
    required this.recipientName,
    required this.recipientPhone,
    required this.addressStreet,
    this.updatedAddress,
    this.saveToAddressBook = true,
  });

  final String recipientName;
  final String recipientPhone;
  final String addressStreet;
  final SavedAddress? updatedAddress;
  final bool saveToAddressBook;
}

/// Mandatory shipping address card for [ProductCheckoutScreen] (`CUST-17`).
class CheckoutAddressCard extends StatelessWidget {
  const CheckoutAddressCard({
    super.key,
    required this.recipientName,
    required this.recipientPhone,
    required this.addressStreet,
    required this.cityLabel,
    required this.onChangeLocation,
    this.onEditRecipient,
    this.onManageAddresses,
    this.isGpsActive = false,
  });

  final String recipientName;
  final String recipientPhone;
  final String addressStreet;
  final String cityLabel;
  final VoidCallback onChangeLocation;
  final VoidCallback? onEditRecipient;
  final VoidCallback? onManageAddresses;
  final bool isGpsActive;

  /// Opens a 9-field modal bottom sheet to edit recipient details & address hierarchy.
  static Future<CheckoutRecipientDetails?> showRecipientEditor(
    BuildContext context, {
    required String recipientName,
    required String recipientPhone,
    required String addressStreet,
    SavedAddress? initialAddress,
  }) {
    final editorKey = GlobalKey<_RecipientEditorFormState>();
    return ServioBottomSheet.show<CheckoutRecipientDetails>(
      context,
      title: 'Detail Penerima',
      subtitle: 'Lengkapi 9 data alamat penerima untuk akurasi kurir & buku alamat',
      stickyFooter: ServioButton.primary(
        label: 'Simpan Detail Penerima',
        onPressed: () => editorKey.currentState?.submit(),
      ),
      child: _RecipientEditorForm(
        key: editorKey,
        initialName: recipientName,
        initialPhone: recipientPhone,
        initialStreet: addressStreet,
        initialAddress: initialAddress,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      PhosphorIconsFill.mapPin,
                      size: 20,
                      color: colors.primaryBright,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        'Alamat Pengiriman',
                        style: textTheme.h3.copyWith(color: colors.textPrimary),
                      ),
                    ),
                  ],
                ),
                TextButton(
                  key: const ValueKey('checkout_change_address_button'),
                  onPressed: onChangeLocation,
                  child: const Text('Ubah'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  recipientName,
                  style: textTheme.bodyPrimary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  recipientPhone,
                  style: AppTypography.tabularStyle(
                    textTheme.bodySecondary.copyWith(
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (isGpsActive)
                  const StatusBadge(
                    label: 'GPS Aktif',
                    tone: StatusBadgeTone.success,
                    compact: true,
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            addressStreet,
            style: textTheme.bodySecondary.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            cityLabel,
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
          if (onEditRecipient != null || onManageAddresses != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                if (onEditRecipient != null)
                  ServioButton.outline(
                    label: 'Edit Penerima',
                    icon: PhosphorIconsRegular.pencilSimple,
                    isExpanded: false,
                    onPressed: onEditRecipient,
                  ),
                if (onManageAddresses != null)
                  ServioButton.outline(
                    key: const ValueKey('checkout_manage_addresses_btn'),
                    label: 'Buku Alamat',
                    icon: PhosphorIconsRegular.addressBook,
                    isExpanded: false,
                    onPressed: onManageAddresses,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _RecipientEditorForm extends StatefulWidget {
  const _RecipientEditorForm({
    super.key,
    required this.initialName,
    required this.initialPhone,
    required this.initialStreet,
    this.initialAddress,
  });

  final String initialName;
  final String initialPhone;
  final String initialStreet;
  final SavedAddress? initialAddress;

  @override
  State<_RecipientEditorForm> createState() => _RecipientEditorFormState();
}

class _RecipientEditorFormState extends State<_RecipientEditorForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _streetController;
  late final TextEditingController _rtRwController;
  late final TextEditingController _postalController;
  late final TextEditingController _landmarkController;

  String _label = 'Rumah';
  String _province = IndonesiaRegionsMock.provinces.first.name;
  String _city = IndonesiaRegionsMock.provinces.first.cities.first.name;
  String _district =
      IndonesiaRegionsMock.provinces.first.cities.first.districts.first.name;
  String _village = IndonesiaRegionsMock
      .provinces
      .first
      .cities
      .first
      .districts
      .first
      .villages
      .first
      .name;
  bool _saveToAddressBook = true;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialAddress;
    _nameController = TextEditingController(text: widget.initialName);
    _phoneController = TextEditingController(text: widget.initialPhone);
    _streetController = TextEditingController(
      text: initial?.streetAddress.isNotEmpty == true
          ? initial!.streetAddress
          : widget.initialStreet,
    );
    _rtRwController = TextEditingController(text: initial?.rtRw ?? '');
    _postalController = TextEditingController(
      text: initial?.postalCode ?? '12190',
    );
    _landmarkController = TextEditingController(text: initial?.landmark ?? '');

    if (initial != null &&
        IndonesiaRegionsMock.provinceNames.contains(initial.province)) {
      _label = initial.label;
      _province = initial.province;
      final cities = IndonesiaRegionsMock.citiesForProvince(_province);
      if (cities.any((c) => c.name == initial.city)) {
        _city = initial.city;
      } else if (cities.isNotEmpty) {
        _city = cities.first.name;
      }
      final districts = IndonesiaRegionsMock.districtsForCity(_province, _city);
      if (districts.any((d) => d.name == initial.district)) {
        _district = initial.district;
      } else if (districts.isNotEmpty) {
        _district = districts.first.name;
      }
      final villages = IndonesiaRegionsMock.villagesForDistrict(
        _province,
        _city,
        _district,
      );
      if (villages.any((v) => v.name == initial.village)) {
        _village = initial.village;
      } else if (villages.isNotEmpty) {
        _village = villages.first.name;
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _streetController.dispose();
    _rtRwController.dispose();
    _postalController.dispose();
    _landmarkController.dispose();
    super.dispose();
  }

  void submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final cities = IndonesiaRegionsMock.citiesForProvince(_province);
    final cityObj = cities.firstWhere(
      (c) => c.name == _city,
      orElse: () => IndonesiaRegionsMock.provinces.first.cities.first,
    );
    final resolvedAddress = SavedAddress(
      id: widget.initialAddress?.id ??
          'addr-chk-${DateTime.now().microsecondsSinceEpoch}',
      label: _label.trim().isEmpty ? 'Rumah' : _label.trim(),
      recipientName: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      province: _province,
      city: cityObj.name,
      district: _district,
      village: _village,
      postalCode: _postalController.text.trim().isEmpty
          ? '12190'
          : _postalController.text.trim(),
      streetAddress: _streetController.text.trim(),
      rtRw: _rtRwController.text.trim().isEmpty
          ? null
          : _rtRwController.text.trim(),
      landmark: _landmarkController.text.trim().isEmpty
          ? null
          : _landmarkController.text.trim(),
      latitude: cityObj.latitude,
      longitude: cityObj.longitude,
      isDefault: widget.initialAddress?.isDefault ?? false,
      cityCode: cityObj.code,
    );
    Navigator.of(context).pop(
      CheckoutRecipientDetails(
        recipientName: _nameController.text.trim(),
        recipientPhone: _phoneController.text.trim(),
        addressStreet: resolvedAddress.fullAddress,
        updatedAddress: resolvedAddress,
        saveToAddressBook: _saveToAddressBook,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final cities = IndonesiaRegionsMock.citiesForProvince(_province);
    final districts = IndonesiaRegionsMock.districtsForCity(_province, _city);
    final villages = IndonesiaRegionsMock.villagesForDistrict(
      _province,
      _city,
      _district,
    );

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ServioTextField(
            controller: _nameController,
            label: 'Nama Penerima',
            hint: 'Masukkan nama lengkap penerima',
            prefixIcon: PhosphorIconsRegular.user,
            validator: (v) =>
                FormValidators.validateRequired(v, 'Nama penerima'),
          ),
          const SizedBox(height: AppSpacing.md),
          ServioTextField(
            controller: _phoneController,
            label: 'Nomor Telepon',
            hint: '08xxxxxxxxxx',
            prefixIcon: PhosphorIconsRegular.phone,
            keyboardType: TextInputType.phone,
            validator: FormValidators.validatePhone,
          ),
          const SizedBox(height: AppSpacing.md),
          ServioTextField(
            controller: _streetController,
            label: 'Alamat Jalan & Patokan',
            hint: 'Nama jalan, nomor rumah, blok',
            prefixIcon: PhosphorIconsRegular.house,
            maxLines: 2,
            validator: (v) =>
                FormValidators.validateRequired(v, 'Alamat jalan'),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: ['Rumah', 'Kantor', 'Apartemen']
                .map(
                  (opt) => ChoiceChip(
                    label: Text(opt),
                    selected: _label == opt,
                    onSelected: (_) => setState(() => _label = opt),
                  ),
                )
                .toList(growable: false),
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<String>(
            key: const ValueKey('checkout_province_dropdown'),
            initialValue: _province,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Provinsi'),
            items: IndonesiaRegionsMock.provinceNames
                .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                .toList(growable: false),
            onChanged: (val) {
              if (val == null) return;
              final nextCities = IndonesiaRegionsMock.citiesForProvince(val);
              final nextCity = nextCities.first;
              final nextDist = nextCity.districts.first;
              final nextVill = nextDist.villages.first;
              setState(() {
                _province = val;
                _city = nextCity.name;
                _district = nextDist.name;
                _village = nextVill.name;
                _postalController.text = nextVill.postalCode;
              });
            },
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<String>(
            key: const ValueKey('checkout_city_dropdown'),
            initialValue: cities.any((c) => c.name == _city)
                ? _city
                : cities.first.name,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Kota / Kabupaten'),
            items: cities
                .map(
                  (c) => DropdownMenuItem(value: c.name, child: Text(c.name)),
                )
                .toList(growable: false),
            onChanged: (val) {
              if (val == null) return;
              final nextDist = IndonesiaRegionsMock.districtsForCity(
                _province,
                val,
              ).first;
              final nextVill = nextDist.villages.first;
              setState(() {
                _city = val;
                _district = nextDist.name;
                _village = nextVill.name;
                _postalController.text = nextVill.postalCode;
              });
            },
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<String>(
            key: const ValueKey('checkout_district_dropdown'),
            initialValue: districts.any((d) => d.name == _district)
                ? _district
                : districts.first.name,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Kecamatan'),
            items: districts
                .map(
                  (d) => DropdownMenuItem(value: d.name, child: Text(d.name)),
                )
                .toList(growable: false),
            onChanged: (val) {
              if (val == null) return;
              final nextVills = IndonesiaRegionsMock.villagesForDistrict(
                _province,
                _city,
                val,
              );
              setState(() {
                _district = val;
                if (nextVills.isNotEmpty) {
                  _village = nextVills.first.name;
                  _postalController.text = nextVills.first.postalCode;
                }
              });
            },
          ),
          if (villages.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              key: const ValueKey('checkout_village_dropdown'),
              initialValue: villages.any((v) => v.name == _village)
                  ? _village
                  : villages.first.name,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Kelurahan'),
              items: villages
                  .map(
                    (v) => DropdownMenuItem(
                      value: v.name,
                      child: Text('${v.name} (${v.postalCode})'),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (val) {
                if (val == null) return;
                final match = villages.where((v) => v.name == val);
                setState(() {
                  _village = val;
                  if (match.isNotEmpty) {
                    _postalController.text = match.first.postalCode;
                  }
                });
              },
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: ServioTextField(
                  key: const ValueKey('checkout_rtrw_field'),
                  controller: _rtRwController,
                  label: 'RT / RW',
                  hint: '004/002',
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: ServioTextField(
                  key: const ValueKey('checkout_postal_field'),
                  controller: _postalController,
                  label: 'Kode Pos',
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ServioTextField(
            controller: _landmarkController,
            label: 'Patokan Lokasi (Opsional)',
            hint: 'Contoh: Sebelah apotek atau gerbang biru',
          ),
          const SizedBox(height: AppSpacing.sm),
          InkWell(
            key: const ValueKey('checkout_save_to_book_checkbox'),
            onTap: () =>
                setState(() => _saveToAddressBook = !_saveToAddressBook),
            borderRadius: AppRadius.inputAll,
            child: Row(
              children: [
                Checkbox(
                  value: _saveToAddressBook,
                  onChanged: (val) =>
                      setState(() => _saveToAddressBook = val ?? true),
                ),
                Expanded(
                  child: Text(
                    'Sinkronkan ke Buku Alamat saya',
                    style: textTheme.bodySecondary.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
