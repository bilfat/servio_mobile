import 'dart:async';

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
import '../services/emsifa_region_service.dart';
import 'address_map_pin_preview.dart';
import 'region_cascade_dropdowns.dart';

/// Cascading `Provinsi -> Kota/Kabupaten -> Kecamatan -> Kelurahan` address form (`CUST-02`, `CUST-27`).
class AddressCascadingForm extends StatefulWidget {
  const AddressCascadingForm({
    super.key,
    required this.isCustomer,
    required this.onSubmit,
    this.initialAddress,
    this.requireRecipientFields = false,
    this.submitLabel = 'Simpan & Gunakan Alamat',
    this.regionService,
    this.enableOfflineFallback = true,
  });

  final bool isCustomer;
  final FutureOr<void> Function(SavedAddress) onSubmit;
  final SavedAddress? initialAddress;
  final bool requireRecipientFields;
  final String submitLabel;
  final EmsifaRegionService? regionService;
  final bool enableOfflineFallback;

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

  late final EmsifaRegionService _regionService;
  late final bool _ownsRegionService;

  String _selectedLabel = 'Rumah';
  String? _selectedProvince;
  String? _selectedCity;
  String? _selectedDistrict;
  String? _selectedVillage;
  bool _isDefault = false;
  double _latitude = -6.2615;
  double _longitude = 106.8106;
  bool _isSubmitting = false;

  List<EmsifaRegionItem> _provinces = const [];
  List<EmsifaRegionItem> _regencies = const [];
  List<EmsifaRegionItem> _districts = const [];
  List<EmsifaRegionItem> _villages = const [];

  bool _loadingProvinces = false;
  bool _loadingRegencies = false;
  bool _loadingDistricts = false;
  bool _loadingVillages = false;
  String? _apiError;
  int _provincesReqId = 0;
  int _regenciesReqId = 0;
  int _districtsReqId = 0;
  int _villagesReqId = 0;
  bool _hasManualRegionSelection = false;

  static const List<String> _labelOptions = [
    'Rumah',
    'Kantor',
    'Apartemen',
    'Lainnya',
  ];

  @override
  void initState() {
    super.initState();
    _ownsRegionService = widget.regionService == null;
    _regionService = widget.regionService ?? EmsifaRegionService();

    final initial = widget.initialAddress;
    if (initial != null) {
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

      if (initial.province.trim().isNotEmpty) {
        _selectedProvince = initial.province;
      }
      if (initial.city.trim().isNotEmpty) {
        _selectedCity = initial.city;
      }
      if (initial.district.trim().isNotEmpty) {
        _selectedDistrict = initial.district;
      }
      if (initial.village.trim().isNotEmpty) {
        _selectedVillage = initial.village;
      }
    }

    Future.microtask(_loadProvinces);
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
    if (_ownsRegionService) {
      _regionService.close();
    }
    super.dispose();
  }

  Future<void> _loadProvinces() async {
    final reqId = ++_provincesReqId;
    if (!mounted) return;
    setState(() {
      _loadingProvinces = true;
      _apiError = null;
    });

    try {
      final list = await _regionService.getProvinces();
      if (!mounted || reqId != _provincesReqId) return;
      setState(() {
        _provinces = list;
        _loadingProvinces = false;
      });
      if (!_hasManualRegionSelection) {
        await _tryMatchInitialProvince(list, reqId);
      }
    } catch (_) {
      if (!mounted || reqId != _provincesReqId) return;
      final fallbackProvinces = widget.enableOfflineFallback
          ? IndonesiaRegionsMock.provinceNames
                .map((name) => EmsifaRegionItem(id: 'mock:$name', name: name))
                .toList(growable: false)
          : const <EmsifaRegionItem>[];
      setState(() {
        _provinces = fallbackProvinces;
        _loadingProvinces = false;
        _apiError =
            'Gagal terhubung ke API Wilayah Indonesia. ${widget.enableOfflineFallback ? 'Menggunakan daftar wilayah offline.' : 'Silakan coba lagi.'}';
      });
      if (fallbackProvinces.isNotEmpty && !_hasManualRegionSelection) {
        await _tryMatchInitialProvince(fallbackProvinces, reqId);
      }
    }
  }

  Future<void> _tryMatchInitialProvince(
    List<EmsifaRegionItem> list,
    int provincesReqId,
  ) async {
    if (_hasManualRegionSelection || provincesReqId != _provincesReqId) return;
    final target = _selectedProvince;
    if (target == null || target.trim().isEmpty) return;
    final matched = _findBestMatch(list, target);
    if (matched == null) return;
    setState(() => _selectedProvince = matched.name);
    await _loadRegencies(matched.id, preserveInitial: true);
  }

  Future<void> _loadRegencies(
    String provinceId, {
    bool preserveInitial = false,
  }) async {
    final reqId = ++_regenciesReqId;
    if (provinceId.startsWith('mock:')) {
      final provName = provinceId.substring('mock:'.length);
      final cities = IndonesiaRegionsMock.citiesForProvince(provName)
          .map((c) => EmsifaRegionItem(id: 'mock_city:$provName:${c.name}', name: c.name))
          .toList(growable: false);
      if (!mounted || reqId != _regenciesReqId) return;
      setState(() {
        _regencies = cities;
        _loadingRegencies = false;
      });
      if (preserveInitial && !_hasManualRegionSelection && _selectedCity != null) {
        final matched = _findBestMatch(cities, _selectedCity!);
        if (matched != null) {
          setState(() => _selectedCity = matched.name);
          await _loadDistricts(matched.id, preserveInitial: true);
        }
      }
      return;
    }

    if (!mounted) return;
    setState(() {
      _loadingRegencies = true;
      _apiError = null;
    });

    try {
      final list = await _regionService.getRegencies(provinceId);
      if (!mounted || reqId != _regenciesReqId) return;
      setState(() {
        _regencies = list;
        _loadingRegencies = false;
      });
      if (preserveInitial && !_hasManualRegionSelection && _selectedCity != null) {
        final matched = _findBestMatch(list, _selectedCity!);
        if (matched != null) {
          setState(() => _selectedCity = matched.name);
          await _loadDistricts(matched.id, preserveInitial: true);
        }
      }
    } catch (_) {
      if (!mounted || reqId != _regenciesReqId) return;
      final provName = _selectedProvince ?? '';
      final fallbackCities = widget.enableOfflineFallback
          ? IndonesiaRegionsMock.citiesForProvince(provName)
                .map((c) => EmsifaRegionItem(id: 'mock_city:$provName:${c.name}', name: c.name))
                .toList(growable: false)
          : const <EmsifaRegionItem>[];
      setState(() {
        _regencies = fallbackCities;
        _loadingRegencies = false;
        _apiError = 'Gagal memuat daftar Kota/Kabupaten. Silakan coba lagi.';
      });
    }
  }

  Future<void> _loadDistricts(
    String regencyId, {
    bool preserveInitial = false,
  }) async {
    final reqId = ++_districtsReqId;
    if (regencyId.startsWith('mock_city:')) {
      final parts = regencyId.split(':');
      final provName = parts.length > 1 ? parts[1] : '';
      final cityName = parts.length > 2 ? parts.sublist(2).join(':') : '';
      final districts = IndonesiaRegionsMock.districtsForCity(provName, cityName)
          .map(
            (d) => EmsifaRegionItem(
              id: 'mock_dist:$provName:$cityName:${d.name}',
              name: d.name,
            ),
          )
          .toList(growable: false);
      if (!mounted || reqId != _districtsReqId) return;
      setState(() {
        _districts = districts;
        _loadingDistricts = false;
      });
      if (preserveInitial &&
          !_hasManualRegionSelection &&
          _selectedDistrict != null) {
        final matched = _findBestMatch(districts, _selectedDistrict!);
        if (matched != null) {
          setState(() => _selectedDistrict = matched.name);
          await _loadVillages(matched.id, preserveInitial: true);
        }
      }
      return;
    }

    if (!mounted) return;
    setState(() {
      _loadingDistricts = true;
      _apiError = null;
    });

    try {
      final list = await _regionService.getDistricts(regencyId);
      if (!mounted || reqId != _districtsReqId) return;
      setState(() {
        _districts = list;
        _loadingDistricts = false;
      });
      if (preserveInitial &&
          !_hasManualRegionSelection &&
          _selectedDistrict != null) {
        final matched = _findBestMatch(list, _selectedDistrict!);
        if (matched != null) {
          setState(() => _selectedDistrict = matched.name);
          await _loadVillages(matched.id, preserveInitial: true);
        }
      }
    } catch (_) {
      if (!mounted || reqId != _districtsReqId) return;
      setState(() {
        _loadingDistricts = false;
        _apiError = 'Gagal memuat daftar Kecamatan. Silakan coba lagi.';
      });
    }
  }

  Future<void> _loadVillages(
    String districtId, {
    bool preserveInitial = false,
  }) async {
    final reqId = ++_villagesReqId;
    if (districtId.startsWith('mock_dist:')) {
      final parts = districtId.split(':');
      final provName = parts.length > 1 ? parts[1] : '';
      final cityName = parts.length > 2 ? parts[2] : '';
      final distName = parts.length > 3 ? parts.sublist(3).join(':') : '';
      final villages =
          IndonesiaRegionsMock.villagesForDistrict(provName, cityName, distName)
              .map(
                (v) => EmsifaRegionItem(
                  id: 'mock_vil:${v.name}',
                  name: v.name,
                  postalCode: v.postalCode,
                ),
              )
              .toList(growable: false);
      if (!mounted || reqId != _villagesReqId) return;
      setState(() {
        _villages = villages;
        _loadingVillages = false;
        if (!preserveInitial && villages.isNotEmpty) {
          _selectedVillage = villages.first.name;
          _postalCodeController.text = villages.first.postalCode ?? '';
        } else if (preserveInitial &&
            !_hasManualRegionSelection &&
            _selectedVillage != null) {
          final matched = _findBestMatch(villages, _selectedVillage!);
          if (matched != null) _selectedVillage = matched.name;
        }
      });
      return;
    }

    if (!mounted) return;
    setState(() {
      _loadingVillages = true;
      _apiError = null;
    });

    try {
      final list = await _regionService.getVillages(districtId);
      if (!mounted || reqId != _villagesReqId) return;
      setState(() {
        _villages = list;
        _loadingVillages = false;
        if (preserveInitial &&
            !_hasManualRegionSelection &&
            _selectedVillage != null) {
          final matched = _findBestMatch(list, _selectedVillage!);
          if (matched != null) _selectedVillage = matched.name;
        }
      });
    } catch (_) {
      if (!mounted || reqId != _villagesReqId) return;
      setState(() {
        _loadingVillages = false;
        _apiError = 'Gagal memuat daftar Kelurahan/Desa. Silakan coba lagi.';
      });
    }
  }

  EmsifaRegionItem? _findBestMatch(
    List<EmsifaRegionItem> items,
    String targetName,
  ) {
    final cleanTarget = targetName.trim().toLowerCase();
    if (cleanTarget.isEmpty) return null;
    for (final item in items) {
      if (item.name.toLowerCase() == cleanTarget) return item;
    }
    final strippedTarget = cleanTarget.replaceFirst(
      RegExp(r'^(kota adm\.|kota|kabupaten|kab\.)\s+'),
      '',
    );
    for (final item in items) {
      final cleanItem = item.name.toLowerCase();
      if (cleanItem == strippedTarget ||
          cleanItem.contains(strippedTarget) ||
          strippedTarget.contains(cleanItem)) {
        return item;
      }
    }
    return null;
  }

  void _onProvinceChanged(String? value) {
    _hasManualRegionSelection = true;
    _provincesReqId++;
    _regenciesReqId++;
    _districtsReqId++;
    _villagesReqId++;
    setState(() {
      _selectedProvince = value;
      _selectedCity = null;
      _selectedDistrict = null;
      _selectedVillage = null;
      _regencies = const [];
      _districts = const [];
      _villages = const [];
      _loadingRegencies = false;
      _loadingDistricts = false;
      _loadingVillages = false;
      _postalCodeController.clear();
    });
    if (value == null) return;
    final matched = _provinces.where((p) => p.name == value).firstOrNull;
    if (matched != null) {
      _loadRegencies(matched.id);
    }
  }

  void _onCityChanged(String? value) {
    _hasManualRegionSelection = true;
    _regenciesReqId++;
    _districtsReqId++;
    _villagesReqId++;
    setState(() {
      _selectedCity = value;
      _selectedDistrict = null;
      _selectedVillage = null;
      _districts = const [];
      _villages = const [];
      _loadingDistricts = false;
      _loadingVillages = false;
      _postalCodeController.clear();
      if (value != null) {
        final official = _resolveOfficialCity(value);
        if (official != null) {
          _latitude = official.latitude;
          _longitude = official.longitude;
        }
      }
    });
    if (value == null) return;
    final matched = _regencies.where((r) => r.name == value).firstOrNull;
    if (matched != null) {
      _loadDistricts(matched.id);
    }
  }

  void _onDistrictChanged(String? value) {
    _hasManualRegionSelection = true;
    _districtsReqId++;
    _villagesReqId++;
    setState(() {
      _selectedDistrict = value;
      _selectedVillage = null;
      _villages = const [];
      _loadingVillages = false;
      final estimated = EmsifaRegionService.estimatePostalCode(value);
      if (estimated != null) {
        _postalCodeController.text = estimated;
      } else {
        _postalCodeController.clear();
      }
    });
    if (value == null) return;
    final matched = _districts.where((d) => d.name == value).firstOrNull;
    if (matched != null) {
      _loadVillages(matched.id);
    }
  }

  void _onVillageChanged(String? value) {
    _hasManualRegionSelection = true;
    _villagesReqId++;
    setState(() {
      _selectedVillage = value;
      final match = _villages.where((v) => v.name == value).firstOrNull;
      if (match?.postalCode != null && match!.postalCode!.isNotEmpty) {
        _postalCodeController.text = match.postalCode!;
      }
    });
  }

  void _retryFailedLoad() {
    final preserveInitial = !_hasManualRegionSelection;
    if (_provinces.isEmpty || _provinces.first.id.startsWith('mock:')) {
      _loadProvinces();
      return;
    }
    if (_selectedProvince != null &&
        (_regencies.isEmpty || _regencies.first.id.startsWith('mock_city:'))) {
      final prov = _provinces.where((p) => p.name == _selectedProvince).firstOrNull;
      if (prov != null) {
        _loadRegencies(prov.id, preserveInitial: preserveInitial);
      }
      return;
    }
    if (_selectedCity != null && _districts.isEmpty) {
      final city = _regencies.where((r) => r.name == _selectedCity).firstOrNull;
      if (city != null) {
        _loadDistricts(city.id, preserveInitial: preserveInitial);
      }
      return;
    }
    if (_selectedDistrict != null && _villages.isEmpty) {
      final dist = _districts.where((d) => d.name == _selectedDistrict).firstOrNull;
      if (dist != null) {
        _loadVillages(dist.id, preserveInitial: preserveInitial);
      }
    }
  }

  void _applyGpsAutofill() {
    _hasManualRegionSelection = true;
    _provincesReqId++;
    _regenciesReqId++;
    _districtsReqId++;
    _villagesReqId++;
    setState(() {
      _loadingProvinces = false;
      _loadingRegencies = false;
      _loadingDistricts = false;
      _loadingVillages = false;
      _apiError = null;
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

  OfficialCity? _resolveOfficialCity(String cityName) {
    final direct = IndonesiaRegionsMock.findCityByName(cityName);
    if (direct != null) return direct;
    final stripped = cityName
        .trim()
        .toLowerCase()
        .replaceFirst(RegExp(r'^(kota adm\.|kota|kabupaten|kab\.)\s+'), '');
    return IndonesiaRegionsMock.findCityByName(stripped);
  }

  Future<void> _handleSubmit() async {
    if (_isSubmitting) return;
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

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
    final cityName = _selectedCity!;
    final officialCity = _resolveOfficialCity(cityName);

    final newAddress = SavedAddress(
      id: widget.initialAddress?.id ??
          'addr-${DateTime.now().microsecondsSinceEpoch}',
      label: resolvedLabel,
      recipientName: recipient,
      phone: phone,
      province: _selectedProvince!,
      city: cityName,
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
      cityCode: officialCity?.code,
    );

    setState(() => _isSubmitting = true);
    try {
      await widget.onSubmit(newAddress);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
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
          RegionCascadeDropdowns(
            provinces: _provinces,
            regencies: _regencies,
            districts: _districts,
            villages: _villages,
            selectedProvince: _selectedProvince,
            selectedCity: _selectedCity,
            selectedDistrict: _selectedDistrict,
            selectedVillage: _selectedVillage,
            postalCode: _postalCodeController.text,
            loadingProvinces: _loadingProvinces,
            loadingRegencies: _loadingRegencies,
            loadingDistricts: _loadingDistricts,
            loadingVillages: _loadingVillages,
            apiError: _apiError,
            onRetry: _retryFailedLoad,
            onProvinceChanged: _onProvinceChanged,
            onCityChanged: _onCityChanged,
            onDistrictChanged: _onDistrictChanged,
            onVillageChanged: _onVillageChanged,
          ),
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
            key: const ValueKey('address_submit_btn'),
            label: widget.submitLabel,
            icon: PhosphorIconsRegular.checkCircle,
            isLoading: _isSubmitting,
            onPressed: _isSubmitting ? null : _handleSubmit,
          ),
        ],
      ),
    );
  }
}
