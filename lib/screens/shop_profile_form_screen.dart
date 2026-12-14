import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../utils/hawassa_coordinates.dart';
import '../utils/shop_directory_utils.dart';
import '../widgets/safe_image.dart';
import '../widgets/shop_card.dart';

class ShopProfileFormScreen extends StatefulWidget {
  final Shop? existingShop;

  const ShopProfileFormScreen({super.key, this.existingShop});

  @override
  State<ShopProfileFormScreen> createState() => _ShopProfileFormScreenState();
}

class _ShopProfileFormScreenState extends State<ShopProfileFormScreen> {
  final _nameCtrl = TextEditingController();
  final _productTypesCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _regionCtrl = TextEditingController(text: 'Sidama Region');
  final _cityCtrl = TextEditingController(text: 'Hawassa');
  final _subCityCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _hoursCtrl = TextEditingController(text: 'Mon–Sat 8:00 AM – 8:00 PM');
  final _phoneCtrl = TextEditingController();
  final _businessPhoneCtrl = TextEditingController();

  String _mainCategory = 'coffee';
  String _neighborhood = 'Piazza';
  PreferredContactMethod _preferredContact = PreferredContactMethod.both;
  ShopAvailabilityStatus _availability = ShopAvailabilityStatus.active;
  bool _publishBusinessPhone = false;
  bool _isPublished = true;
  String _logoUrl = '';
  String _coverUrl = '';
  double? _latitude;
  double? _longitude;

  bool _saving = false;
  bool _locating = false;
  bool _previewMode = false;
  Map<String, String> _errors = {};

  @override
  void initState() {
    super.initState();
    final existing = widget.existingShop;
    if (existing != null) {
      _nameCtrl.text = existing.name;
      _mainCategory = normalizeShopMainCategory(existing.mainCategory);
      _productTypesCtrl.text = existing.productTypes.join(', ');
      _descCtrl.text = existing.description;
      _regionCtrl.text = existing.region;
      _cityCtrl.text = existing.city;
      _subCityCtrl.text = existing.subCity ?? '';
      _neighborhood = existing.neighborhood;
      _addressCtrl.text = existing.address;
      _hoursCtrl.text = existing.operatingHours ?? '';
      _phoneCtrl.text = existing.phoneNumber;
      _businessPhoneCtrl.text = existing.businessPhoneNumber ?? '';
      _publishBusinessPhone = existing.publishBusinessPhone;
      _preferredContact = existing.preferredContactMethod;
      _availability = existing.availabilityStatus;
      _isPublished = existing.isPublished;
      _logoUrl = existing.logoUrl;
      _coverUrl = existing.coverImageUrl;
      _latitude = existing.latitude;
      _longitude = existing.longitude;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final profile = context.read<AppState>().userProfile;
        if (profile?.phoneNumber != null && _phoneCtrl.text.isEmpty) {
          _phoneCtrl.text = profile!.phoneNumber!;
        }
      });
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _productTypesCtrl.dispose();
    _descCtrl.dispose();
    _regionCtrl.dispose();
    _cityCtrl.dispose();
    _subCityCtrl.dispose();
    _addressCtrl.dispose();
    _hoursCtrl.dispose();
    _phoneCtrl.dispose();
    _businessPhoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage({required bool isCover}) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: isCover ? 1024 : 512,
      imageQuality: 72,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final dataUrl = 'data:image/jpeg;base64,${base64Encode(bytes)}';
    if (dataUrl.length > kMaxImageUploadDataUrlLength) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Image is too large. Please pick a smaller photo.'),
          ),
        );
      }
      return;
    }
    setState(() {
      if (isCover) {
        _coverUrl = dataUrl;
      } else {
        _logoUrl = dataUrl;
      }
    });
  }

  Future<void> _captureGps() async {
    setState(() => _locating = true);
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permission denied.')),
          );
        }
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
      setState(() {
        _latitude = pos.latitude;
        _longitude = pos.longitude;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not read GPS coordinates.')),
        );
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Shop _buildPreviewShop(AppState state) {
    final now = DateTime.now().toUtc().toIso8601String();
    return Shop(
      shopId: widget.existingShop?.shopId ?? 'preview',
      ownerUid: state.firebaseUser?.uid ?? '',
      name: _nameCtrl.text.trim().isEmpty
          ? 'Your Shop Name'
          : _nameCtrl.text.trim(),
      slug: 'preview',
      description: _descCtrl.text.trim(),
      logoUrl: _logoUrl,
      coverImageUrl: _coverUrl,
      phoneNumber: _phoneCtrl.text.trim(),
      businessPhoneNumber: _businessPhoneCtrl.text.trim(),
      publishBusinessPhone: _publishBusinessPhone,
      preferredContactMethod: _preferredContact,
      mainCategory: _mainCategory,
      productTypes: sanitizeProductTypes(_productTypesCtrl.text),
      region: _regionCtrl.text.trim(),
      city: _cityCtrl.text.trim(),
      subCity: _subCityCtrl.text.trim(),
      neighborhood: _neighborhood,
      address: _addressCtrl.text.trim(),
      latitude: _latitude,
      longitude: _longitude,
      operatingHours: _hoursCtrl.text.trim(),
      status: widget.existingShop?.status ?? 'approved',
      verificationStatus: widget.existingShop?.verificationStatus ?? 'approved',
      availabilityStatus: _availability,
      isPublished: _isPublished,
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<void> _save(AppState state) async {
    final validation = validateShopProfileForm(
      name: _nameCtrl.text,
      mainCategory: _mainCategory,
      productTypesRaw: _productTypesCtrl.text,
      description: _descCtrl.text,
      neighborhood: _neighborhood,
      address: _addressCtrl.text,
      phoneNumber: _phoneCtrl.text,
      businessPhoneNumber: _businessPhoneCtrl.text,
      publishBusinessPhone: _publishBusinessPhone,
    );
    if (validation.isNotEmpty) {
      setState(() => _errors = validation);
      return;
    }

    setState(() {
      _saving = true;
      _errors = {};
    });

    try {
      final saved = await state.apiService.saveShopProfile(
        shopId: widget.existingShop?.shopId,
        payload: {
          'name': _nameCtrl.text.trim(),
          'mainCategory': _mainCategory,
          'productTypes': sanitizeProductTypes(_productTypesCtrl.text),
          'description': _descCtrl.text.trim(),
          'logoUrl': _logoUrl,
          'coverImageUrl': _coverUrl,
          'region': _regionCtrl.text.trim(),
          'city': _cityCtrl.text.trim(),
          'subCity': _subCityCtrl.text.trim(),
          'neighborhood': _neighborhood,
          'address': _addressCtrl.text.trim(),
          if (_latitude != null) 'latitude': _latitude,
          if (_longitude != null) 'longitude': _longitude,
          'operatingHours': _hoursCtrl.text.trim(),
          'phoneNumber': _phoneCtrl.text.trim(),
          'businessPhoneNumber': _businessPhoneCtrl.text.trim(),
          'publishBusinessPhone': _publishBusinessPhone,
          'preferredContactMethod':
              Shop.preferredContactToWire(_preferredContact),
          'availabilityStatus': Shop.availabilityToWire(_availability),
          'isPublished': _isPublished,
        },
      );
      await state.refreshShopsFromApi();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved shop profile: ${saved.name}')),
        );
        Navigator.of(context).pop(saved);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isEdit = widget.existingShop != null;
    final neighborhoods =
        kHawassaNeighborhoods.where((n) => n != 'All Hawassa').toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEdit ? state.t('editShopProfile') : state.t('createShopProfile'),
        ),
        actions: [
          TextButton(
            onPressed: () => setState(() => _previewMode = !_previewMode),
            child: Text(_previewMode ? 'Edit' : 'Preview'),
          ),
        ],
      ),
      body: _previewMode
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Live Directory Card Preview',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 12),
                ShopCard(
                  shop: _buildPreviewShop(state),
                  viewShopLabel: state.t('viewShop'),
                  connectLabel: state.t('connectOwner'),
                  verifiedLabel: state.t('verified'),
                  activeLabel: state.t('active'),
                  tempClosedLabel: state.t('tempClosed'),
                  onViewShop: () {},
                  onConnectOwner: () {},
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                Text(
                  'No individual product listings required — customers can call or chat with you directly.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => _pickImage(isCover: false),
                      child: Column(
                        children: [
                          SafeNetworkImage(
                            url: _logoUrl,
                            fallbackLabel: _nameCtrl.text,
                            width: 72,
                            height: 72,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Pick Logo',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickImage(isCover: true),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: Text(
                          _coverUrl.isEmpty
                              ? 'Upload Cover Photo (Optional)'
                              : 'Change Cover Photo',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _nameCtrl,
                  decoration: InputDecoration(
                    labelText: 'Shop Name *',
                    errorText: _errors['name'],
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _mainCategory,
                  decoration: const InputDecoration(labelText: 'Main Category *'),
                  items: kShopDirectoryCategories
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.slug,
                          child: Text(c.label),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _mainCategory = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _productTypesCtrl,
                  decoration: InputDecoration(
                    labelText: 'Product Types Sold (comma-separated) *',
                    hintText: 'e.g. Sidama Green Beans, Roasted Coffee, Honey',
                    errorText: _errors['productTypes'],
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _descCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Shop Description *',
                    errorText: _errors['description'],
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: neighborhoods.contains(_neighborhood)
                      ? _neighborhood
                      : 'Piazza',
                  decoration: const InputDecoration(
                    labelText: 'Hawassa Neighborhood *',
                  ),
                  items: neighborhoods
                      .map((n) => DropdownMenuItem(value: n, child: Text(n)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _neighborhood = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _addressCtrl,
                  decoration: InputDecoration(
                    labelText: 'Street / Building / Stall Location *',
                    errorText: _errors['address'],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _regionCtrl,
                        decoration: const InputDecoration(labelText: 'Region'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _cityCtrl,
                        decoration: const InputDecoration(labelText: 'City'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _subCityCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Sub-city (Optional)',
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _locating ? null : _captureGps,
                  icon: const Icon(Icons.my_location_rounded, size: 18),
                  label: Text(
                    _latitude != null && _longitude != null
                        ? 'GPS Pin: ${_latitude!.toStringAsFixed(4)}, ${_longitude!.toStringAsFixed(4)}'
                        : 'Capture Optional GPS Coordinates',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _hoursCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Opening Hours (Optional)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Registered Owner Phone *',
                    hintText: '+251 91 234 5678',
                    errorText: _errors['phoneNumber'],
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Publish separate business phone number'),
                  value: _publishBusinessPhone,
                  onChanged: (v) => setState(() => _publishBusinessPhone = v),
                ),
                if (_publishBusinessPhone)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TextField(
                      controller: _businessPhoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: 'Business Phone Number',
                        errorText: _errors['businessPhoneNumber'],
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                DropdownButtonFormField<PreferredContactMethod>(
                  value: _preferredContact,
                  decoration: const InputDecoration(
                    labelText: 'Preferred Contact Method',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: PreferredContactMethod.both,
                      child: Text('Phone Call & In-App Chat'),
                    ),
                    DropdownMenuItem(
                      value: PreferredContactMethod.phone,
                      child: Text('Phone Call First'),
                    ),
                    DropdownMenuItem(
                      value: PreferredContactMethod.chat,
                      child: Text('In-App Chat First'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _preferredContact = v);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<ShopAvailabilityStatus>(
                  value: _availability,
                  decoration: const InputDecoration(labelText: 'Shop Status'),
                  items: const [
                    DropdownMenuItem(
                      value: ShopAvailabilityStatus.active,
                      child: Text('Active (Open)'),
                    ),
                    DropdownMenuItem(
                      value: ShopAvailabilityStatus.temporarilyClosed,
                      child: Text('Temporarily Closed'),
                    ),
                    DropdownMenuItem(
                      value: ShopAvailabilityStatus.inactive,
                      child: Text('Inactive (Hidden)'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _availability = v);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Publish in Discover Shops directory'),
                  subtitle: const Text(
                    'Requires merchant verification from Web Admin Control System',
                  ),
                  value: _isPublished,
                  onChanged: (v) => setState(() => _isPublished = v),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _saving ? null : () => _save(state),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(isEdit ? 'Save Shop Profile' : 'Create Shop Profile'),
                ),
              ],
            ),
    );
  }
}
