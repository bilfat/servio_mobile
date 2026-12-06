import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/constants/indonesia_regions_mock.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/form_validators.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../models/saved_address.dart';

/// Cascading `Provinsi -> Kota/Kabupaten -> Kecamatan` address form (`CUST-02`).
class AddressCascadingForm extends StatefulWidget {
  const AddressCascadingForm({
    super.key,
    required this.isCustomer,
    required this.onSubmit,
  });

  final bool isCustomer;
  final ValueChanged<SavedAddress> onSubmit;

  @override
  State<AddressCascadingForm> createState() => _AddressCascadingFormState();
}

class _AddressCascadingFormState extends State<AddressCascadingForm> {
  final _formKey = GlobalKey<FormState>();
  final _recipientController = TextEditingController();
  final _phoneController = TextEditingController();
  final _streetController = TextEditingController();
  final _landmarkController = TextEditingController();

  String _selectedLabel = 'Rumah';
  String? _selectedProvince;
  String? _selectedCity;
  String? _selectedDistrict;
  String? _selectedVillage;
  String _postalCode = '';

  static const List<String> _labelOptions = ['Rumah', 'Kantor', 'Apartemen'];

  @override
  void dispose() {
    _recipientController.dispose();
    _phoneController.dispose();
    _streetController.dispose();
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
      _postalCode = '';
    });
  }

  void _onCityChanged(String? value) {
    setState(() {
      _selectedCity = value;
      _selectedDistrict = null;
      _selectedVillage = null;
      _postalCode = '';
    });
  }

  void _onDistrictChanged(String? value) {
    setState(() {
      _selectedDistrict = value;
      final villages = _availableVillages;
      if (villages.isNotEmpty) {
        _selectedVillage = villages.first.name;
        _postalCode = villages.first.postalCode;
      } else {
        _selectedVillage = null;
        _postalCode = '';
      }
    });
  }

  void _onVillageChanged(String? value) {
    setState(() {
      _selectedVillage = value;
      final match = _availableVillages.where((v) => v.name == value);
      if (match.isNotEmpty) {
        _postalCode = match.first.postalCode;
      }
    });
  }

  void _handleSubmit() {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final cityObj = _availableCities.firstWhere(
      (c) => c.name == _selectedCity,
      orElse: () => _availableCities.first,
    );

    final recipient = _recipientController.text.trim().isNotEmpty
        ? _recipientController.text.trim()
        : (widget.isCustomer ? 'Pelanggan Servio' : 'Tamu Servio');
    final phone = _phoneController.text.trim().isNotEmpty
        ? _phoneController.text.trim()
        : '081200000000';

    final newAddress = SavedAddress(
      id: 'addr-${DateTime.now().microsecondsSinceEpoch}',
      label: _selectedLabel,
      recipientName: recipient,
      phone: phone,
      province: _selectedProvince!,
      city: cityObj.name,
      district: _selectedDistrict!,
      village: _selectedVillage ?? _selectedDistrict!,
      postalCode: _postalCode.isNotEmpty ? _postalCode : '10000',
      streetAddress: _streetController.text.trim(),
      landmark: _landmarkController.text.trim().isNotEmpty
          ? _landmarkController.text.trim()
          : null,
      latitude: cityObj.latitude,
      longitude: cityObj.longitude,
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
                  helperText: _postalCode.isNotEmpty
                      ? 'Kode Pos otomatis: $_postalCode'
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
          ServioTextField(
            controller: _recipientController,
            label: 'Nama Penerima (Opsional)',
            hint: 'Nama lengkap penerima atau kontak lokasi',
            prefixIcon: PhosphorIconsRegular.user,
          ),
          const SizedBox(height: AppSpacing.md),
          ServioTextField(
            key: const ValueKey('address_phone_field'),
            controller: _phoneController,
            label: 'Nomor Telepon (Opsional)',
            hint: '0812xxxxxxxx',
            prefixIcon: PhosphorIconsRegular.phone,
            keyboardType: TextInputType.phone,
            validator: (value) {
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
          const SizedBox(height: AppSpacing.lg),
          ServioButton.primary(
            label: 'Simpan & Gunakan Alamat',
            icon: PhosphorIconsRegular.checkCircle,
            onPressed: _handleSubmit,
          ),
        ],
      ),
    );
  }
}
