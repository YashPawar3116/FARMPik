import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/crop_catalog.dart';
import '../services/location_service.dart';

const _forest = Color(0xFF075A43);
const _deepForest = Color(0xFF064633);
const _leaf = Color(0xFF4D8A5E);
const _ink = Color(0xFF24332A);
const _muted = Color(0xFF3F5B49);
const _card = Color(0xF2EAF3E5);

class ListProduceScreen extends StatefulWidget {
  const ListProduceScreen({super.key});

  @override
  State<ListProduceScreen> createState() => _ListProduceScreenState();
}

class _ListProduceScreenState extends State<ListProduceScreen> {
  static const _varieties = <String, List<String>>{
    'Onion': ['N-53', 'Bhima Shakti', 'Pusa Red', 'Other'],
    'Tomato': ['Arka Rakshak', 'Abhinav', 'Pusa Ruby', 'Other'],
    'Potato': ['Kufri Jyoti', 'Kufri Pukhraj', 'Kufri Chipsona', 'Other'],
    'Rice': ['Basmati', 'Sona Masuri', 'Local variety', 'Other'],
    'Wheat': ['Sharbati', 'Lokwan', 'HD-2967', 'Other'],
    'Maize': ['Sweet corn', 'Dent corn', 'Local variety', 'Other'],
  };

  final _firstPageKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  final _customVarietyController = TextEditingController();
  final _notesController = TextEditingController();
  final _lotController = TextEditingController();
  final _dateController = TextEditingController();
  final _locationService = GeolocatorFarmLocationService();
  final _imagePicker = ImagePicker();
  final List<XFile> _photos = [];

  String _category = 'Vegetables';
  String _crop = 'Onion';
  String _variety = 'N-53';
  String _unit = 'Quintal';
  String _grade = 'Grade A';
  String _size = 'Medium';
  String _packaging = 'Gunny bag (50 kg)';
  XFile? _video;
  FarmLocation? _farmLocation;
  DateTime? _harvestDate;
  String? _locationError;
  bool _loadingLocation = false;
  bool _qualityPage = false;
  int _locationRequestId = 0;

  List<CropOption> get _categoryCrops => cropCatalog
      .where((crop) => crop.category == _category)
      .toList(growable: false);

  List<String> get _varietyOptions =>
      _varieties[_crop] ?? const ['Local variety', 'Other'];

  @override
  void initState() {
    super.initState();
    _quantityController.text = '45';
    unawaited(_loadLocation());
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _customVarietyController.dispose();
    _notesController.dispose();
    _lotController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _loadLocation() async {
    final requestId = ++_locationRequestId;
    setState(() {
      _loadingLocation = true;
      _locationError = null;
    });
    try {
      final location = await _locationService.getCurrentLocation();
      if (!mounted || requestId != _locationRequestId) return;
      setState(() => _farmLocation = location);
    } catch (error) {
      if (!mounted || requestId != _locationRequestId) return;
      setState(
        () => _locationError = error.toString().replaceFirst('Bad state: ', ''),
      );
    } finally {
      if (mounted && requestId == _locationRequestId) {
        setState(() => _loadingLocation = false);
      }
    }
  }

  Future<void> _editLocation() async {
    ++_locationRequestId;
    setState(() => _loadingLocation = false);
    final result = await showDialog<Object>(
      context: context,
      builder: (_) => _FarmLocationEditor(initialLocation: _farmLocation),
    );
    if (!mounted) return;
    if (result is FarmLocation) {
      setState(() {
        _farmLocation = result;
        _locationError = null;
      });
    } else if (result == _LocationEditorAction.useDeviceLocation) {
      await _loadLocation();
    }
  }

  Future<void> _selectHarvestDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _harvestDate ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme
              .copyWith(primary: _forest, onPrimary: Colors.white),
        ),
        child: child!,
      ),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _harvestDate = selected;
      _dateController.text = _formatDate(selected);
    });
  }

  void _continueToQuality() {
    if (!_firstPageKey.currentState!.validate()) return;
    if (_farmLocation == null) {
      _showMessage('Add a farm location before continuing.');
      return;
    }
    setState(() => _qualityPage = true);
  }

  Future<void> _pickPhotos() async {
    final remaining = 4 - _photos.length;
    if (remaining <= 0) {
      _showMessage('You can add up to four photos.');
      return;
    }
    try {
      final images = await _imagePicker.pickMultiImage(
        imageQuality: 85,
        maxWidth: 1600,
        limit: remaining,
      );
      if (!mounted || images.isEmpty) return;
      setState(() => _photos.addAll(images.take(remaining)));
    } catch (error) {
      _showMessage('Could not open the photo picker: $error');
    }
  }

  Future<void> _pickVideo() async {
    try {
      final video = await _imagePicker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(minutes: 2),
      );
      if (video != null && mounted) setState(() => _video = video);
    } catch (error) {
      _showMessage('Could not open the video picker: $error');
    }
  }

  Future<void> _publishPreview() async {
    if (_photos.isEmpty) {
      _showMessage('Add at least one produce photo to complete your listing.');
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.fact_check_outlined, color: _forest, size: 38),
        title: const Text('Listing details complete'),
        content: const Text(
          'Your listing has been reviewed on this device. A produce-listing '
          'service is not connected yet, so it has not been published or sent.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Continue editing'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(this.context);
            },
            style: FilledButton.styleFrom(backgroundColor: _forest),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: _deepForest),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFDAEBCF),
    body: Stack(
      fit: StackFit.expand,
      children: [
        ColorFiltered(
          colorFilter: const ColorFilter.mode(
            Color(0x0C001D0D),
            BlendMode.darken,
          ),
          child: ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: 0.7, sigmaY: 0.7),
            child: Image.asset(
              'assets/images/background1.png',
              fit: BoxFit.cover,
            ),
          ),
        ),
        SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: _qualityPage ? _buildQualityPage() : _buildProducePage(),
              ),
              _buildFooter(),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _buildHeader() => Padding(
    padding: const EdgeInsets.fromLTRB(12, 4, 18, 2),
    child: Row(
      children: [
        IconButton(
          tooltip: 'Back',
          onPressed: () {
            if (_qualityPage) {
              setState(() => _qualityPage = false);
            } else {
              Navigator.pop(context);
            }
          },
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _forest),
        ),
        const Expanded(
          child: Center(
            child: Text(
              'FARMPiK',
              style: TextStyle(
                color: _deepForest,
                fontSize: 17,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4,
              ),
            ),
          ),
        ),
        SizedBox(
          width: 48,
          child: Icon(
            _qualityPage ? Icons.verified_outlined : Icons.eco_outlined,
            color: _forest,
          ),
        ),
      ],
    ),
  );

  Widget _buildProducePage() => Form(
    key: _firstPageKey,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 20),
      children: [
        SizedBox(
          height: 174,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: _deepForest,
                border: Border.all(color: _leaf, width: 1.5),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/ListProduce.png',
                    fit: BoxFit.contain,
                    alignment: Alignment.center,
                  ),
                  const Align(
                    alignment: Alignment(0.08, -0.42),
                    child: Text(
                      'Create Your Lot',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontFamily: 'Lobster',
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .5,
                        shadows: [
                          Shadow(
                            color: Color(0xC0000000),
                            blurRadius: 7,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Share your harvest with buyers',
          style: TextStyle(color: _muted, fontSize: 14),
        ),
        const SizedBox(height: 11),
        _lotProgressCard(),
        const SizedBox(height: 11),
        _sectionCard(
          title: 'Produce details',
          subtitle: 'Choose the crop and tell us what is ready to sell.',
          child: Column(
            children: [
              _dropdownField(
                label: 'Crop category',
                value: _category,
                options: cropCategories.where((item) => item != 'All').toList(),
                onChanged: (value) {
                  if (value == null) return;
                  final crops = cropCatalog
                      .where((crop) => crop.category == value)
                      .toList(growable: false);
                  setState(() {
                    _category = value;
                    _crop = crops.first.name;
                    _variety =
                        (_varieties[_crop] ?? const ['Local variety']).first;
                    _customVarietyController.clear();
                  });
                },
              ),
              const SizedBox(height: 12),
              _cropDropdownField(),
              const SizedBox(height: 12),
              _dropdownField(
                label: 'Variety',
                value: _variety,
                options: _varietyOptions,
                onChanged: (value) {
                  if (value != null) setState(() => _variety = value);
                },
              ),
              if (_variety == 'Other') ...[
                const SizedBox(height: 12),
                _textField(
                  label: 'Enter variety',
                  controller: _customVarietyController,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a variety'
                      : null,
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: _textField(
                      label: 'Quantity',
                      controller: _quantityController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (value) {
                        final amount = double.tryParse(value?.trim() ?? '');
                        if (amount == null || !amount.isFinite || amount <= 0) {
                          return 'Enter a valid quantity';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: _dropdownField(
                      label: 'Unit',
                      value: _unit,
                      options: const ['Quintal', 'Kg', 'Tonnes', 'Crates'],
                      onChanged: (value) {
                        if (value != null) setState(() => _unit = value);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _textField(
                label: 'Lot / batch number (optional)',
                controller: _lotController,
                hintText: 'e.g. LOT-2026-01',
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _sectionCard(
          title: 'Ready-to-sell date',
          subtitle: 'When will this produce be ready for collection?',
          child: TextFormField(
            controller: _dateController,
            readOnly: true,
            onTap: _selectHarvestDate,
            validator: (_) =>
                _harvestDate == null ? 'Select a ready-to-sell date' : null,
            decoration: _inputDecoration(
              'Select date',
              prefixIcon: const Icon(Icons.calendar_month_outlined),
              suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _locationCard(),
      ],
    ),
  );

  Widget _lotProgressCard() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
    decoration: BoxDecoration(
      color: const Color(0xFFE0EEDC),
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: _leaf.withValues(alpha: .55)),
    ),
    child: Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: _forest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.inventory_2_outlined,
            color: Colors.white,
            size: 20,
          ),
        ),
        const SizedBox(width: 11),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Lot details',
                style: TextStyle(
                  color: _deepForest,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Step 1 of 2 · Crop, quantity and availability',
                style: TextStyle(color: _muted, fontSize: 10),
              ),
              SizedBox(height: 7),
              ClipRRect(
                borderRadius: BorderRadius.all(Radius.circular(4)),
                child: LinearProgressIndicator(
                  value: .5,
                  minHeight: 4,
                  backgroundColor: Color(0xFFC9DCC6),
                  valueColor: AlwaysStoppedAnimation<Color>(_leaf),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        const Text(
          '1 / 2',
          style: TextStyle(
            color: _forest,
            fontSize: 11,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    ),
  );

  Widget _buildQualityPage() => ListView(
    padding: const EdgeInsets.fromLTRB(18, 6, 18, 20),
    children: [
      _buildProgress(),
      const SizedBox(height: 14),
      const Text(
        'Quality Details',
        style: TextStyle(
          color: _deepForest,
          fontSize: 26,
          fontWeight: FontWeight.w900,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        '$_crop · ${_quantityController.text.trim()} $_unit',
        style: const TextStyle(
          color: _muted,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 12),
      _sectionCard(
        title: 'Quality and packing',
        subtitle: 'Help buyers understand the condition of your produce.',
        child: Column(
          children: [
            _dropdownField(
              label: 'Quality grade',
              value: _grade,
              options: const ['Grade A', 'Grade B', 'Grade C'],
              onChanged: (value) {
                if (value != null) setState(() => _grade = value);
              },
            ),
            const SizedBox(height: 12),
            _dropdownField(
              label: 'Size / calibre',
              value: _size,
              options: const ['Small', 'Medium', 'Large', 'Mixed / assorted'],
              onChanged: (value) {
                if (value != null) setState(() => _size = value);
              },
            ),
            const SizedBox(height: 12),
            _dropdownField(
              label: 'Packaging',
              value: _packaging,
              options: const [
                'Gunny bag (50 kg)',
                'Mesh bag (25 kg)',
                'Plastic crate',
                'Loose / bulk',
                'Other',
              ],
              onChanged: (value) {
                if (value != null) setState(() => _packaging = value);
              },
            ),
            const SizedBox(height: 12),
            _textField(
              label: 'Notes for buyers (optional)',
              controller: _notesController,
              maxLines: 3,
              hintText: 'Add details about freshness, handling, or storage.',
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      _sectionCard(
        title: 'Produce photos',
        subtitle: 'Add up to 4 clear photos. At least one photo is required.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              onPressed: _photos.length == 4 ? null : _pickPhotos,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: Text('Add Photos (${_photos.length}/4)'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _forest,
                side: const BorderSide(color: _leaf),
                minimumSize: const Size.fromHeight(48),
              ),
            ),
            if (_photos.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 9,
                runSpacing: 9,
                children: [
                  for (var index = 0; index < _photos.length; index++)
                    _photoTile(_photos[index], index),
                ],
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 12),
      _sectionCard(
        title: 'Optional video',
        subtitle: 'Choose a short video from your device.',
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickVideo,
                icon: const Icon(Icons.videocam_outlined),
                label: Text(
                  _video == null ? 'Add Video' : 'Video: ${_video!.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _forest,
                  side: const BorderSide(color: _leaf),
                  minimumSize: const Size.fromHeight(46),
                ),
              ),
            ),
            if (_video != null) ...[
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Remove video',
                onPressed: () => setState(() => _video = null),
                icon: const Icon(Icons.close, color: _forest),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 12),
      _locationCard(compact: true),
      const SizedBox(height: 12),
      _reviewCard(),
    ],
  );

  Widget _buildProgress() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
    decoration: BoxDecoration(
      color: _card,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: _leaf.withValues(alpha: .35)),
    ),
    child: Row(
      children: [
        _progressStep('Produce', complete: true),
        _progressConnector(),
        _progressStep('Quantity', complete: true),
        _progressConnector(),
        _progressStep('Quality', active: true),
        _progressConnector(),
        _progressStep('Location'),
        _progressConnector(),
        _progressStep('Review'),
      ],
    ),
  );

  Widget _progressStep(
    String label, {
    bool complete = false,
    bool active = false,
  }) => Expanded(
    child: Column(
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: active || complete
              ? _forest
              : const Color(0xFFE2E9E0),
          child: Icon(
            complete && !active ? Icons.check : Icons.circle,
            size: complete && !active ? 16 : 9,
            color: active || complete ? Colors.white : _muted,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: active || complete ? _forest : _muted,
            fontSize: 10,
            fontWeight: active ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    ),
  );

  Widget _progressConnector() => Container(
    width: 12,
    height: 2,
    margin: const EdgeInsets.only(bottom: 17),
    color: _leaf.withValues(alpha: .5),
  );

  Widget _locationCard({bool compact = false}) => _sectionCard(
    title: 'Farm location',
    subtitle: compact
        ? 'Confirm where this produce is available.'
        : 'Your location helps buyers plan collection.',
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: const Color(0xFFE7F2E3),
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(Icons.location_on_outlined, color: _forest),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _loadingLocation
                    ? 'Finding your location...'
                    : _farmLocation == null
                    ? 'Location not set'
                    : _farmLocation!.source == FarmLocationSource.gps
                    ? 'Current GPS location'
                    : 'Manual farm location',
                style: const TextStyle(
                  color: _ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              if (_farmLocation != null)
                Text(
                  '${_farmLocation!.latitude.toStringAsFixed(5)}, '
                  '${_farmLocation!.longitude.toStringAsFixed(5)}',
                  style: const TextStyle(color: _muted, fontSize: 12),
                )
              else if (_locationError != null)
                Text(
                  _locationError!,
                  style: const TextStyle(
                    color: Color(0xFF9A3D2B),
                    fontSize: 12,
                  ),
                )
              else
                const Text(
                  'GPS coordinates will appear here.',
                  style: TextStyle(color: _muted, fontSize: 12),
                ),
            ],
          ),
        ),
        if (_loadingLocation) ...[
          const Icon(Icons.gps_fixed, color: _leaf, size: 18),
          const SizedBox(width: 4),
        ],
        TextButton(
          onPressed: _editLocation,
          style: TextButton.styleFrom(foregroundColor: _forest),
          child: Text(_farmLocation == null ? 'Set' : 'Edit'),
        ),
      ],
    ),
  );

  Widget _reviewCard() => _sectionCard(
    title: 'Review your listing',
    subtitle: 'Check the details before finishing.',
    child: Column(
      children: [
        _reviewRow('Crop', '$_crop · $_varietyLabel'),
        _reviewRow('Quantity', '${_quantityController.text.trim()} $_unit'),
        _reviewRow('Ready date', _dateController.text),
        _reviewRow('Quality', '$_grade · $_size'),
        _reviewRow('Packaging', _packaging),
        if (_farmLocation != null)
          _reviewRow(
            'Location',
            '${_farmLocation!.latitude.toStringAsFixed(4)}, '
                '${_farmLocation!.longitude.toStringAsFixed(4)}',
          ),
        _reviewRow(
          'Photos',
          '${_photos.length} attached${_video == null ? '' : ' · video attached'}',
        ),
      ],
    ),
  );

  Widget _reviewRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 90,
          child: Text(label, style: const TextStyle(color: _muted)),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(color: _ink, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );

  Widget _photoTile(XFile photo, int index) => _PhotoEvidenceTile(
    key: ValueKey(photo.path),
    photo: photo,
    onRemove: () => setState(() => _photos.removeAt(index)),
  );

  Widget _sectionCard({
    required String title,
    required String subtitle,
    required Widget child,
  }) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: _card,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: _leaf.withValues(alpha: .58), width: 1.1),
      boxShadow: const [
        BoxShadow(
          color: Color(0x14063724),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFD8EACF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(_sectionIcon(title), color: _forest, size: 21),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: _deepForest,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        child,
      ],
    ),
  );

  IconData _sectionIcon(String title) {
    if (title.toLowerCase().contains('location')) {
      return Icons.location_on_outlined;
    }
    if (title.toLowerCase().contains('date')) {
      return Icons.calendar_month_outlined;
    }
    if (title.toLowerCase().contains('photo')) {
      return Icons.photo_library_outlined;
    }
    if (title.toLowerCase().contains('video')) {
      return Icons.videocam_outlined;
    }
    if (title.toLowerCase().contains('quality')) {
      return Icons.verified_outlined;
    }
    if (title.toLowerCase().contains('review')) {
      return Icons.fact_check_outlined;
    }
    return Icons.grass_outlined;
  }

  Widget _dropdownField({
    required String label,
    required String value,
    required List<String> options,
    required ValueChanged<String?> onChanged,
  }) => DropdownButtonFormField<String>(
    initialValue: value,
    isExpanded: true,
    menuMaxHeight: 360,
    dropdownColor: const Color(0xFFEAF3E8),
    style: const TextStyle(color: _ink, fontSize: 14),
    decoration: _inputDecoration(label),
    items: options
        .map(
          (option) => DropdownMenuItem<String>(
            value: option,
            child: Text(option, overflow: TextOverflow.ellipsis),
          ),
        )
        .toList(growable: false),
    onChanged: onChanged,
  );

  Widget _cropDropdownField() {
    final crops = _categoryCrops;
    return DropdownButtonFormField<String>(
      initialValue: _crop,
      isExpanded: true,
      menuMaxHeight: 360,
      dropdownColor: const Color(0xFFEAF3E8),
      style: const TextStyle(color: _ink, fontSize: 14),
      decoration: _inputDecoration('Crop'),
      selectedItemBuilder: (_) => crops
          .map((crop) => _cropChoice(crop, compact: true))
          .toList(growable: false),
      items: crops
          .map(
            (crop) => DropdownMenuItem<String>(
              value: crop.name,
              child: _cropChoice(crop),
            ),
          )
          .toList(growable: false),
      onChanged: (value) {
        if (value == null) return;
        setState(() {
          _crop = value;
          _variety = (_varieties[_crop] ?? const ['Local variety']).first;
          _customVarietyController.clear();
        });
      },
    );
  }

  Widget _cropChoice(CropOption crop, {bool compact = false}) => Row(
    children: [
      Image.asset(
        crop.asset,
        width: compact ? 27 : 32,
        height: compact ? 27 : 32,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) =>
            const Icon(Icons.eco_outlined, color: _leaf, size: 25),
      ),
      const SizedBox(width: 9),
      Expanded(
        child: Text(
          crop.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: _ink),
        ),
      ),
    ],
  );

  Widget _textField({
    required String label,
    required TextEditingController controller,
    String? hintText,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    int maxLines = 1,
  }) => TextFormField(
    controller: controller,
    keyboardType: keyboardType,
    validator: validator,
    maxLines: maxLines,
    maxLength: maxLines > 1 ? 2000 : null,
    style: const TextStyle(color: _ink, fontSize: 14),
    decoration: _inputDecoration(label, hintText: hintText),
  );

  InputDecoration _inputDecoration(
    String label, {
    String? hintText,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) => InputDecoration(
    labelText: label,
    hintText: hintText,
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: const Color(0xFFEAF3E8),
    labelStyle: const TextStyle(color: _muted),
    floatingLabelStyle: const TextStyle(color: _forest),
    hintStyle: const TextStyle(color: _muted),
    contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: Color(0xFF91B39A)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: Color(0xFF91B39A)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: _forest, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: Color(0xFFB34C3B)),
    ),
  );

  Widget _buildFooter() => Container(
    padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
    decoration: BoxDecoration(
      color: const Color(0xF2EAF3E5),
      border: Border(top: BorderSide(color: _leaf.withValues(alpha: .28))),
    ),
    child: SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton.icon(
        onPressed: _qualityPage ? _publishPreview : _continueToQuality,
        icon: Icon(
          _qualityPage ? Icons.check_circle_outline : Icons.arrow_forward,
        ),
        label: Text(_qualityPage ? 'Publish Produce' : 'Continue'),
        style: FilledButton.styleFrom(
          backgroundColor: _forest,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
    ),
  );

  String get _varietyLabel =>
      _variety == 'Other' ? _customVarietyController.text.trim() : _variety;
}

class _PhotoEvidenceTile extends StatefulWidget {
  const _PhotoEvidenceTile({
    super.key,
    required this.photo,
    required this.onRemove,
  });

  final XFile photo;
  final VoidCallback onRemove;

  @override
  State<_PhotoEvidenceTile> createState() => _PhotoEvidenceTileState();
}

class _PhotoEvidenceTileState extends State<_PhotoEvidenceTile> {
  late final Future<Uint8List> _photoBytes = widget.photo.readAsBytes();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 76,
    height: 76,
    child: Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: FutureBuilder<Uint8List>(
            future: _photoBytes,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(
                  child: Icon(Icons.broken_image_outlined, color: _muted),
                );
              }
              if (!snapshot.hasData) {
                return const Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                );
              }
              return Image.memory(
                snapshot.data!,
                width: 76,
                height: 76,
                fit: BoxFit.cover,
              );
            },
          ),
        ),
        Positioned(
          right: 3,
          top: 3,
          child: InkWell(
            onTap: widget.onRemove,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, size: 15, color: _deepForest),
            ),
          ),
        ),
      ],
    ),
  );
}

enum _LocationEditorAction { useDeviceLocation }

class _FarmLocationEditor extends StatefulWidget {
  const _FarmLocationEditor({required this.initialLocation});

  final FarmLocation? initialLocation;

  @override
  State<_FarmLocationEditor> createState() => _FarmLocationEditorState();
}

class _FarmLocationEditorState extends State<_FarmLocationEditor> {
  final _formKey = GlobalKey<FormState>();
  late final _latitudeController = TextEditingController(
    text: widget.initialLocation?.latitude.toString() ?? '',
  );
  late final _longitudeController = TextEditingController(
    text: widget.initialLocation?.longitude.toString() ?? '',
  );

  @override
  void dispose() {
    _latitudeController.dispose();
    _longitudeController.dispose();
    super.dispose();
  }

  String? _validateCoordinate(String? value, double minimum, double maximum) {
    final coordinate = double.tryParse(value?.trim() ?? '');
    if (coordinate == null || !coordinate.isFinite) {
      return 'Enter a valid coordinate';
    }
    if (coordinate < minimum || coordinate > maximum) {
      return 'Enter a value between $minimum and $maximum';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Farm location'),
    content: Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _latitudeController,
            decoration: const InputDecoration(labelText: 'Latitude'),
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            validator: (value) => _validateCoordinate(value, -90, 90),
          ),
          TextFormField(
            controller: _longitudeController,
            decoration: const InputDecoration(labelText: 'Longitude'),
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            validator: (value) => _validateCoordinate(value, -180, 180),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () =>
            Navigator.pop(context, _LocationEditorAction.useDeviceLocation),
        child: const Text('Use device location'),
      ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          if (!_formKey.currentState!.validate()) return;
          Navigator.pop(
            context,
            FarmLocation(
              latitude: double.parse(_latitudeController.text.trim()),
              longitude: double.parse(_longitudeController.text.trim()),
              source: FarmLocationSource.manual,
            ),
          );
        },
        style: FilledButton.styleFrom(backgroundColor: _forest),
        child: const Text('Use location'),
      ),
    ],
  );
}

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';
