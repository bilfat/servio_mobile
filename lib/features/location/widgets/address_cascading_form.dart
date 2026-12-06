import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/constants/indonesia_regions_mock.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/form_validators.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../models/saved_address.dart';
import 'address_map_pin_preview.dart';

/// Cascading `Provinsi -> Kota/Kabupaten -> Kecamatan` address form (`CUST-02`, `CUST-27`).
class AddressCascadingForm extends StatefulWidget {
  const AddressCascadingForm({
    super.key,
    required this.isCustomer,
    required this.onSubmit,
    this.initialAddress,
    this.requireRecipientFields = false,
    this.submitLabel = 'Simpan & Gunakan Alamat',
  });

  final bool isCustomer;
  final ValueChanged<SavedAddress> onSubmit;
  final SavedAddress? initialAddress;
  final bool requireRecipientFields;
  final String submitLabel;

  @override
  State<AddressCascadingForm> createState() => _AddressCascadingFormState();
}

class _AddressCascadingFormState extends State<AddressCascadingForm> {
  final _formKey = GlobalKey<FormState>();
  final _customLabelController = TextEditingController();
  final _recipientController = TextEditingController();
  final _phoneController = TextEditingController();
  final _streetController = TextEditingController();
  final _rtRwController = TextEditingController();
  final _postalCodeController = TextEditingController();
  final _landmarkController = TextEditingController();

  String _selectedLabel = 'Rumah';
  String? _selectedProvince;
  String? _selectedCity;
  String? _selectedDistrict;
  String? _selectedVillage;
  bool _isDefault = false;
  double _latitude = -6.2615;
  double _longitude = 106.8106;

  static const List<String> _labelOptions = [
    'Rumah',
    'Kantor',
    'Apartemen',
    'Lainnya',
  ];

  @override
  void initState() {
    super.initState();
    final initial = widget.initialAddress;
    if (initial == null) return;

    if (const ['Rumah', 'Kantor', 'Apartemen'].contains(initial.label)) {
      _selectedLabel = initial.label;
    } else if (initial.label.trim().isNotEmpty) {
      _selectedLabel = 'Lainnya';
      _customLabelController.text = initial.label;
    }

    _recipientController.text = initial.recipientName;
    _phoneController.text = initial.phone;
    _streetController.text = initial.streetAddress;
    _rtRwController.text = initial.rtRw ?? '';
    _postalCodeController.text = initial.postalCode;
    _landmarkController.text = initial.landmark ?? '';
    _isDefault = initial.isDefault;
    _latitude = initial.latitude;
    _longitude = initial.longitude;

    if (IndonesiaRegionsMock.provinceNames.contains(initial.province)) {
      _selectedProvince = initial.province;
      final cities = _availableCities;
      final matchedCity = cities.where(
        (c) =>
            c.name.toLowerCase() == initial.city.toLowerCase() ||
            c.code == initial.cityCode,
      );
      if (matchedCity.isNotEmpty) {
        _selectedCity = matchedCity.first.name;
        final districts = _availableDistricts;
        final matchedDist = districts.where(
          (d) => d.name.toLowerCase() == initial.district.toLowerCase(),
        );
        if (matchedDist.isNotEmpty) {
          _selectedDistrict = matchedDist.first.name;
          final villages = _availableVillages;
          final matchedVill = villages.where(
            (v) => v.name.toLowerCase() == initial.village.toLowerCase(),
          );
          if (matchedVill.isNotEmpty) {
            _selectedVillage = matchedVill.first.name;
          }
        }
      }
    }
  }

  @override
  void dispose() {
    _customLabelController.dispose();
    _recipientController.dispose();
    _phoneController.dispose();
    _streetController.dispose();
    _rtRwController.dispose();
    _postalCodeController.dispose();
    _landmarkController.dispose();
    super.dispose();
  }

  List<RegionCity> get _availableCities {
    if (_selectedProvince == null) return const [];
    return IndonesiaRegionsMock.citiesForProvince(_selectedProvince!);
  }

  List<RegionDistrict> get _availableDistricts {
    if (_selectedProvince == null || _selectedCity == null) return const [];
    return IndonesiaRegionsMock.districtsForCity(
      _selectedProvince!,
      _selectedCity!,
    );
  }

  List<RegionVillage> get _availableVillages {
    if (_selectedProvince == null ||
        _selectedCity == null ||
        _selectedDistrict == null) {
      return const [];
    }
    return IndonesiaRegionsMock.villagesForDistrict(
      _selectedProvince!,
      _selectedCity!,
      _selectedDistrict!,
    );
  }

  void _onProvinceChanged(String? value) {
    setState(() {
      _selectedProvince = value;
      _selectedCity = null;
      _selectedDistrict = null;
      _selectedVillage = null;
      _postalCodeController.clear();
    });
  }

  void _onCityChanged(String? value) {
    setState(() {
      _selectedCity = value;
      _selectedDistrict = null;
      _selectedVillage = null;
      _postalCodeController.clear();
      final match = _availableCities.where((c) => c.name == value);
      if (match.isNotEmpty) {
        _latitude = match.first.latitude;
        _longitude = match.first.longitude;
      }
    });
  }

  void _onDistrictChanged(String? value) {
    setState(() {
      _selectedDistrict = value;
      final villages = _availableVillages;
      if (villages.isNotEmpty) {
        _selectedVillage = villages.first.name;
        _postalCodeController.text = villages.first.postalCode;
      } else {
        _selectedVillage = null;
        _postalCodeController.clear();
      }
    });
  }

  void _onVillageChanged(String? value) {
    setState(() {
      _selectedVillage = value;
      final match = _availableVillages.where((v) => v.name == value);
      if (match.isNotEmpty) {
        _postalCodeController.text = match.first.postalCode;
      }
    });
  }

  void _applyGpsAutofill() {
    setState(() {
      _selectedProvince = 'DKI Jakarta';
      _selectedCity = 'Jakarta Selatan';
      _selectedDistrict = 'Kebayoran Baru';
      _selectedVillage = 'Senayan';
      _postalCodeController.text = '12190';
      if (_streetController.text.trim().isEmpty) {
        _streetController.text = 'Jl. Asia Afrika Pintu IX (GPS Terdeteksi)';
      }
      _latitude = -6.2442;
      _longitude = 106.7988;
    });
    FloatingToast.show(
      context,
      message: 'Lokasi GPS Kebayoran Baru terdeteksi & diisi otomatis.',
      type: ToastType.info,
    );
  }

  void _handleSubmit() {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final cityObj = _availableCities.firstWhere(
      (c) => c.name == _selectedCity,
      orElse: () => _availableCities.first,
    );

    final resolvedLabel = _selectedLabel == 'Lainnya' &&
            _customLabelController.text.trim().isNotEmpty
        ? _customLabelController.text.trim()
        : _selectedLabel;
    final recipient = _recipientController.text.trim().isNotEmpty
        ? _recipientController.text.trim()
        : (widget.isCustomer ? 'Pelanggan Servio' : 'Tamu Servio');
    final phone = _phoneController.text.trim().isNotEmpty
        ? _phoneController.text.trim()
        : '081200000000';
    final postal = _postalCodeController.text.trim().isNotEmpty
        ? _postalCodeController.text.trim()
        : '10000';
    final rtRw = _rtRwController.text.trim();

    final newAddress = SavedAddress(
      id: widget.initialAddress?.id ??
          'addr-${DateTime.now().microsecondsSinceEpoch}',
      label: resolvedLabel,
      recipientName: recipient,
      phone: phone,
      province: _selectedProvince!,
      city: cityObj.name,
      district: _selectedDistrict!,
      village: _selectedVillage ?? _selectedDistrict!,
      postalCode: postal,
      streetAddress: _streetController.text.trim(),
      rtRw: rtRw.isNotEmpty ? rtRw : null,
      landmark: _landmarkController.text.trim().isNotEmpty
          ? _landmarkController.text.trim()
          : null,
      latitude: _latitude,
      longitude: _longitude,
      isDefault: _isDefault,
      cityCode: cityObj.code,
    );

    widget.onSubmit(newAddress);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ServioButton.outline(
            key: const ValueKey('address_gps_autofill_btn'),
            label: 'Gunakan GPS Saat Ini (Isi Wilayah Otomatis)',
            icon: PhosphorIconsRegular.crosshair,
            onPressed: _applyGpsAutofill,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Label Alamat',
            style: textTheme.bodySecondary.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: _labelOptions
                .map((label) {
                  final selected = _selectedLabel == label;
                  return ChoiceChip(
                    label: Text(label),
                    selected: selected,
                    onSelected: (_) => setState(() => _selectedLabel = label),
                    selectedColor: colors.sky,
                    backgroundColor: colors.surfaceSoft,
                    labelStyle: textTheme.caption.copyWith(
                      color: selected
                          ? colors.primaryBright
                          : colors.textPrimary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    side: BorderSide(
                      color: selected ? colors.primaryBright : colors.border,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.pillAll,
                    ),
                  );
                })
                .toList(growable: false),
          ),
          if (_selectedLabel == 'Lainnya') ...[
            const SizedBox(height: AppSpacing.md),
            ServioTextField(
              key: const ValueKey('address_custom_label_field'),
              controller: _customLabelController,
              label: 'Nama Label Kustom *',
              hint: 'Contoh: Rumah Orang Tua / Gudang',
              prefixIcon: PhosphorIconsRegular.tag,
              validator: (value) =>
                  FormValidators.validateRequired(value, 'Label alamat'),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          AddressMapPinPreview(
            latitude: _latitude,
            longitude: _longitude,
            cityLabel: _selectedCity ?? '',
            onAdjustPin: (nextLat, nextLng) {
              setState(() {
                _latitude = nextLat;
                _longitude = nextLng;
              });
            },
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<String>(
            key: const ValueKey('address_province_dropdown'),
            initialValue: _selectedProvince,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Provinsi',
              hintText: 'Pilih provinsi',
            ),
            items: IndonesiaRegionsMock.provinceNames
                .map(
                  (name) => DropdownMenuItem<String>(
                    value: name,
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(growable: false),
            validator: (value) =>
                FormValidators.validateRequired(value, 'Provinsi'),
            onChanged: _onProvinceChanged,
          ),
          const SizedBox(height: AppSpacing.md),
          KeyedSubtree(
            key: ValueKey('city_scope_${_selectedProvince ?? 'none'}'),
            child: DropdownButtonFormField<String>(
              key: const ValueKey('address_city_dropdown'),
              initialValue: _selectedCity,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Kota / Kabupaten',
                hintText: 'Pilih kota/kabupaten',
              ),
              items: _availableCities
                  .map(
                    (city) => DropdownMenuItem<String>(
                      value: city.name,
                      child: Text(
                        city.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(growable: false),
              validator: (value) =>
                  FormValidators.validateRequired(value, 'Kota/Kabupaten'),
              onChanged: _availableCities.isEmpty ? null : _onCityChanged,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          KeyedSubtree(
            key: ValueKey('district_scope_${_selectedCity ?? 'none'}'),
            child: DropdownButtonFormField<String>(
              key: const ValueKey('address_district_dropdown'),
              initialValue: _selectedDistrict,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Kecamatan',
                hintText: 'Pilih kecamatan',
              ),
              items: _availableDistricts
                  .map(
                    (district) => DropdownMenuItem<String>(
                      value: district.name,
                      child: Text(
                        district.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(growable: false),
              validator: (value) =>
                  FormValidators.validateRequired(value, 'Kecamatan'),
              onChanged:
                  _availableDistricts.isEmpty ? null : _onDistrictChanged,
            ),
          ),
          if (_availableVillages.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            KeyedSubtree(
              key: ValueKey('village_scope_${_selectedDistrict ?? 'none'}'),
              child: DropdownButtonFormField<String>(
                key: const ValueKey('address_village_dropdown'),
                initialValue: _selectedVillage,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Kelurahan (Opsional)',
                  helperText: _postalCodeController.text.isNotEmpty
                      ? 'Kode Pos otomatis: ${_postalCodeController.text}'
                      : null,
                ),
                items: _availableVillages
                    .map(
                      (village) => DropdownMenuItem<String>(
                        value: village.name,
                        child: Text(
                          '${village.name} (${village.postalCode})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(growable: false),
                onChanged: _onVillageChanged,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          ServioTextField(
            key: const ValueKey('address_street_field'),
            controller: _streetController,
            label: 'Alamat Jalan / Detail Lokasi',
            hint: 'Contoh: Jl. Dharmawangsa Raya No. 18',
            prefixIcon: PhosphorIconsRegular.houseLine,
            maxLines: 2,
            validator: (value) {
              final requiredErr = FormValidators.validateRequired(
                value,
                'Alamat jalan',
              );
              if (requiredErr != null) return requiredErr;
              if (value!.trim().length < 5) {
                return 'Alamat jalan minimal 5 karakter';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: ServioTextField(
                  key: const ValueKey('address_rtrw_field'),
                  controller: _rtRwController,
                  label: 'RT / RW (Opsional)',
                  hint: '004/002',
                  prefixIcon: PhosphorIconsRegular.signpost,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: ServioTextField(
                  key: const ValueKey('address_postal_field'),
                  controller: _postalCodeController,
                  label: 'Kode Pos',
                  hint: '12160',
                  prefixIcon: PhosphorIconsRegular.envelopeSimple,
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ServioTextField(
            key: const ValueKey('address_recipient_field'),
            controller: _recipientController,
            label: widget.requireRecipientFields
                ? 'Nama Penerima *'
                : 'Nama Penerima (Opsional)',
            hint: 'Nama lengkap penerima atau kontak lokasi',
            prefixIcon: PhosphorIconsRegular.user,
            validator: widget.requireRecipientFields
                ? (v) => FormValidators.validateRequired(v, 'Nama penerima')
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          ServioTextField(
            key: const ValueKey('address_phone_field'),
            controller: _phoneController,
            label: widget.requireRecipientFields
                ? 'Nomor Telepon *'
                : 'Nomor Telepon (Opsional)',
            hint: '0812xxxxxxxx',
            prefixIcon: PhosphorIconsRegular.phone,
            keyboardType: TextInputType.phone,
            validator: (value) {
              if (widget.requireRecipientFields) {
                final req = FormValidators.validateRequired(
                  value,
                  'Nomor telepon',
                );
                if (req != null) return req;
                return FormValidators.validatePhone(value);
              }
              if (value == null || value.trim().isEmpty) return null;
              return FormValidators.validatePhone(value);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          ServioTextField(
            controller: _landmarkController,
            label: 'Patokan Lokasi (Opsional)',
            hint: 'Contoh: Depan apotek atau gerbang biru',
            prefixIcon: PhosphorIconsRegular.navigationArrow,
          ),
          const SizedBox(height: AppSpacing.sm),
          InkWell(
            key: const ValueKey('address_is_default_checkbox'),
            onTap: () => setState(() => _isDefault = !_isDefault),
            borderRadius: AppRadius.inputAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                children: [
                  Checkbox(
                    value: _isDefault,
                    onChanged: (val) =>
                        setState(() => _isDefault = val ?? false),
                  ),
                  Expanded(
                    child: Text(
                      'Jadikan sebagai alamat utama',
                      style: textTheme.bodySecondary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          ServioButton.primary(
            label: widget.submitLabel,
            icon: PhosphorIconsRegular.checkCircle,
            onPressed: _handleSubmit,
          ),
        ],
      ),
    );
  }
}
