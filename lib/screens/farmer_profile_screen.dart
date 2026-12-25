import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../data/crop_catalog.dart';
import '../data/maharashtra_locations.dart';

const _forest = Color(0xFF075A43);
const _leafy = Color(0xFF438B3D);
const _ink = Color(0xFF183D30);
const _muted = Color(0xFF385C4A);
const _panel = Color(0xF1EFF7EC);
const _fieldFill = Color(0xFFE7F1E5);

class FarmerProfileScreen extends StatefulWidget {
  const FarmerProfileScreen({super.key});

  @override
  State<FarmerProfileScreen> createState() => _FarmerProfileScreenState();
}

class _FarmerProfileScreenState extends State<FarmerProfileScreen> {
  final _personalFormKey = GlobalKey<FormState>();
  final _farmFormKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _otherDistrictController = TextEditingController();
  final _otherTalukaController = TextEditingController();
  final _villageController = TextEditingController();
  final _cropSearchController = TextEditingController();
  final _aboutController = TextEditingController();
  final Set<String> _selectedCrops = {};

  int _step = 0;
  String? _district;
  String? _taluka;
  String? _farmSize;
  String? _cultivation;
  bool? _hasFpo;
  bool? _hasStorage;
  String? _cropError;
  String? _cultivationError;
  String? _fpoError;
  String? _storageError;

  List<String>? get _talukaOptions =>
      _district == null ? null : districtTalukas[_district];

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _otherDistrictController.dispose();
    _otherTalukaController.dispose();
    _villageController.dispose();
    _cropSearchController.dispose();
    _aboutController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFE4F0DF),
    body: Stack(
      fit: StackFit.expand,
      children: [
        ImageFiltered(
          imageFilter: ui.ImageFilter.blur(sigmaX: .5, sigmaY: .5),
          child: Image.asset(
            'assets/images/background.png',
            fit: BoxFit.cover,
          ),
        ),
        const ColoredBox(color: Color(0x1AEBF5E7)),
        SafeArea(
          child: Column(
            children: [
              _buildTopBar(),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                  children: [
                    _buildHeading(),
                    const SizedBox(height: 15),
                    _buildProgress(),
                    const SizedBox(height: 15),
                    if (_step == 0) _buildPersonalStep(),
                    if (_step == 1) _buildFarmStep(),
                    if (_step == 2) _buildReviewStep(),
                  ],
                ),
              ),
              _actions(),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _buildTopBar() => Padding(
    padding: const EdgeInsets.fromLTRB(12, 4, 16, 0),
    child: Row(
      children: [
        IconButton(
          tooltip: 'Back',
          onPressed: () {
            if (_step > 0) {
              setState(() => _step--);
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
                color: _forest,
                fontSize: 17,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.3,
              ),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xFFE1F0DE),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _leafy.withValues(alpha: .35)),
          ),
          child: const Text(
            'FARMER',
            style: TextStyle(
              color: _forest,
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: .6,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildHeading() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Complete your profile',
        style: TextStyle(
          color: _ink,
          fontSize: 25,
          fontWeight: FontWeight.w900,
        ),
      ),
      const SizedBox(height: 4),
      const Text(
        'Tell us about your farm so we can tailor your experience.',
        style: TextStyle(color: _muted, fontSize: 13, height: 1.4),
      ),
    ],
  );

  Widget _buildProgress() => Container(
    padding: const EdgeInsets.fromLTRB(13, 13, 13, 15),
    decoration: BoxDecoration(
      color: _panel,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: _leafy.withValues(alpha: .35)),
    ),
    child: Column(
      children: [
        Row(
          children: [
            for (var index = 0; index < 3; index++) ...[
              _progressStep(
                index,
                const [
                  'Personal & Location',
                  'Farm Profile',
                  'Review & Publish',
                ][index],
              ),
              if (index < 2)
                Expanded(
                  child: Container(
                    height: 2,
                    margin: const EdgeInsets.only(
                      bottom: 19,
                      left: 3,
                      right: 3,
                    ),
                    color: index < _step ? _leafy : const Color(0xFFB7CCB7),
                  ),
                ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
            value: (_step + 1) / 3,
            minHeight: 5,
            backgroundColor: const Color(0xFFD8E5D6),
            valueColor: const AlwaysStoppedAnimation<Color>(_leafy),
          ),
        ),
      ],
    ),
  );

  Widget _progressStep(int index, String label) => SizedBox(
    width: 82,
    child: Column(
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: index <= _step ? _leafy : const Color(0xFFE4EDE2),
          child: Text(
            index < _step ? '✓' : '${index + 1}',
            style: TextStyle(
              color: index <= _step ? Colors.white : _muted,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: index == _step ? _forest : _muted,
            fontSize: 10,
            height: 1.15,
            fontWeight: index == _step ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    ),
  );

  Widget _buildPersonalStep() => Form(
    key: _personalFormKey,
    child: Column(
      children: [
        _profilePanel(
          title: 'Personal & Location',
          subtitle: 'Add your contact details and farm location.',
          icon: Icons.person_pin_circle_outlined,
          child: Column(
            children: [
              _textField(
                controller: _nameController,
                label: 'Full name',
                icon: Icons.person_outline,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter your full name'
                    : null,
              ),
              const SizedBox(height: 12),
              _textField(
                controller: _phoneController,
                label: 'Phone number',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                validator: (value) {
                  final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
                  return digits.length < 10
                      ? 'Enter a valid phone number'
                      : null;
                },
              ),
              const SizedBox(height: 12),
              _dropdown(
                label: 'District',
                value: _district,
                options: maharashtraDistricts,
                icon: Icons.map_outlined,
                validator: (value) =>
                    value == null ? 'Select your district' : null,
                onChanged: (value) {
                  setState(() {
                    _district = value;
                    _taluka = null;
                    _otherDistrictController.clear();
                    _otherTalukaController.clear();
                  });
                },
              ),
              if (_district == 'Other') ...[
                const SizedBox(height: 12),
                _textField(
                  controller: _otherDistrictController,
                  label: 'Enter district',
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter your district'
                      : null,
                ),
              ],
              const SizedBox(height: 12),
              if (_talukaOptions != null)
                _dropdown(
                  label: 'Taluka',
                  value: _taluka,
                  options: _talukaOptions!,
                  icon: Icons.account_tree_outlined,
                  validator: (value) =>
                      value == null ? 'Select your taluka' : null,
                  onChanged: (value) => setState(() => _taluka = value),
                )
              else
                _textField(
                  controller: _otherTalukaController,
                  label: 'Taluka / Tehsil',
                  icon: Icons.account_tree_outlined,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter your taluka'
                      : null,
                ),
              if (_taluka == 'Other') ...[
                const SizedBox(height: 12),
                _textField(
                  controller: _otherTalukaController,
                  label: 'Enter taluka',
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter your taluka'
                      : null,
                ),
              ],
              const SizedBox(height: 12),
              _textField(
                controller: _villageController,
                label: 'Village',
                hint: 'Search or enter your village',
                icon: Icons.search_rounded,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter your village'
                    : null,
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _buildFarmStep() => Form(
    key: _farmFormKey,
    child: Column(
      children: [
        _profilePanel(
          title: 'Farm Profile',
          subtitle: 'Choose all crops you grow and share farm details.',
          icon: Icons.agriculture_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _fieldLabel('Crops grown', required: true),
              const SizedBox(height: 7),
              _cropPicker(),
              if (_cropError != null) ...[
                const SizedBox(height: 6),
                Text(
                  _cropError!,
                  style: const TextStyle(
                    color: Color(0xFFAA4438),
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 17),
              _dropdown(
                label: 'Farm / land size',
                value: _farmSize,
                options: const [
                  'Less than 1 hectare',
                  '1 - 2 hectares',
                  '2 - 5 hectares',
                  '5 - 10 hectares',
                  'More than 10 hectares',
                ],
                icon: Icons.landscape_outlined,
                validator: (value) =>
                    value == null ? 'Select your farm size' : null,
                onChanged: (value) => setState(() => _farmSize = value),
              ),
              const SizedBox(height: 17),
              _choiceGroup(
                title: 'Cultivation type',
                required: true,
                error: _cultivationError,
                values: const ['Irrigated', 'Rainfed', 'Both'],
                selected: _cultivation,
                onSelected: (value) => setState(() {
                  _cultivation = value;
                  _cultivationError = null;
                }),
              ),
              const SizedBox(height: 17),
              _choiceGroup(
                title: 'FPO / Cooperative association',
                required: true,
                error: _fpoError,
                values: const ['Yes', 'No'],
                selected: _hasFpo == null
                    ? null
                    : _hasFpo!
                    ? 'Yes'
                    : 'No',
                onSelected: (value) => setState(() {
                  _hasFpo = value == 'Yes';
                  _fpoError = null;
                }),
              ),
              const SizedBox(height: 17),
              _choiceGroup(
                title: 'Storage access',
                required: true,
                error: _storageError,
                values: const ['Available', 'Not available'],
                selected: _hasStorage == null
                    ? null
                    : _hasStorage!
                    ? 'Available'
                    : 'Not available',
                onSelected: (value) => setState(() {
                  _hasStorage = value == 'Available';
                  _storageError = null;
                }),
              ),
              const SizedBox(height: 17),
              _textField(
                controller: _aboutController,
                label: 'About the farm (optional)',
                hint: 'Add a short description of your farm.',
                icon: Icons.notes_rounded,
                maxLines: 3,
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _cropPicker() {
    final search = _cropSearchController.text.trim().toLowerCase();
    final categories = cropCategories.where((category) {
      if (category == 'All') return false;
      return cropCatalog.any(
        (crop) =>
            crop.category == category &&
            (search.isEmpty || crop.name.toLowerCase().contains(search)),
      );
    });

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF4F8F1),
        border: Border.all(color: const Color(0xFF8BAF92)),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        children: [
          TextField(
            controller: _cropSearchController,
            onChanged: (_) => setState(() => _cropError = null),
            decoration: InputDecoration(
              hintText: 'Search crops...',
              hintStyle: const TextStyle(color: _muted),
              prefixIcon: const Icon(Icons.search_rounded, color: _leafy),
              filled: true,
              fillColor: const Color(0xFFE5F0E2),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          if (_selectedCrops.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 9, 10, 3),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final crop in _selectedCrops)
                    Chip(
                      label: Text(crop),
                      deleteIcon: const Icon(Icons.close, size: 16),
                      onDeleted: () =>
                          setState(() => _selectedCrops.remove(crop)),
                      backgroundColor: const Color(0xFFD3EACA),
                      labelStyle: const TextStyle(
                        color: _forest,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                      side: BorderSide(color: _leafy.withValues(alpha: .38)),
                    ),
                ],
              ),
            ),
          for (final category in categories) _cropCategory(category, search),
          if (!categories.isNotEmpty)
            const Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'No crops match your search.',
                style: TextStyle(color: _muted),
              ),
            ),
        ],
      ),
    );
  }

  Widget _cropCategory(String category, String search) {
    final crops = cropCatalog
        .where(
          (crop) =>
              crop.category == category &&
              (search.isEmpty || crop.name.toLowerCase().contains(search)),
        )
        .toList(growable: false);
    final count = crops
        .where((crop) => _selectedCrops.contains(crop.name))
        .length;

    return Theme(
      data: Theme.of(context).copyWith(
        dividerColor: Colors.transparent,
        splashColor: _leafy.withValues(alpha: .08),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: ExpansionTile(
          key: ValueKey('$category-$search'),
          initiallyExpanded: search.isNotEmpty,
          tilePadding: const EdgeInsets.symmetric(horizontal: 12),
          childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  category,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (count > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _leafy,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$count selected',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          children: [
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                for (final crop in crops)
                  FilterChip(
                    label: Text(crop.name),
                    selected: _selectedCrops.contains(crop.name),
                    onSelected: (selected) => setState(() {
                      if (selected) {
                        _selectedCrops.add(crop.name);
                      } else {
                        _selectedCrops.remove(crop.name);
                      }
                      _cropError = null;
                    }),
                    selectedColor: const Color(0xFFC9E5BE),
                    backgroundColor: Colors.white,
                    checkmarkColor: _forest,
                    labelStyle: TextStyle(
                      color: _selectedCrops.contains(crop.name)
                          ? _forest
                          : _muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    side: BorderSide(
                      color: _selectedCrops.contains(crop.name)
                          ? _leafy
                          : const Color(0xFFA8BDA7),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewStep() {
    final name = _nameController.text.trim();
    final initials = name
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
    final district = _district == 'Other'
        ? _otherDistrictController.text.trim()
        : _district ?? '';
    final taluka = _taluka == 'Other'
        ? _otherTalukaController.text.trim()
        : _taluka ?? _otherTalukaController.text.trim();

    return Column(
      children: [
        _profilePanel(
          title: 'Review & Publish',
          subtitle: 'Review your farmer profile details.',
          icon: Icons.fact_check_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F0DF),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 25,
                      backgroundColor: _leafy,
                      child: Text(
                        initials.isEmpty ? 'F' : initials,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              color: _ink,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Farmer · $taluka, $district',
                            style: const TextStyle(color: _muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 13),
              _reviewInfo('Personal & Location', [
                name,
                _phoneController.text.trim(),
                '$taluka, $district',
                _villageController.text.trim(),
              ], Icons.person_outline),
              const SizedBox(height: 9),
              _reviewInfo('Farm size', [
                _farmSize ?? '—',
              ], Icons.landscape_outlined),
              const SizedBox(height: 9),
              _reviewInfo(
                'Crops grown',
                _selectedCrops.isEmpty
                    ? ['—']
                    : cropCatalog
                          .where((crop) => _selectedCrops.contains(crop.name))
                          .map((crop) => crop.name)
                          .toList(),
                Icons.grass_outlined,
              ),
              const SizedBox(height: 9),
              _reviewInfo('Cultivation', [
                _cultivation ?? '—',
              ], Icons.water_drop_outlined),
              const SizedBox(height: 9),
              _reviewInfo('FPO / Cooperative', [
                _hasFpo == true ? 'Yes' : 'No',
              ], Icons.groups_outlined),
              const SizedBox(height: 9),
              _reviewInfo('Storage', [
                _hasStorage == true ? 'Available' : 'Not available',
              ], Icons.warehouse_outlined),
              if (_aboutController.text.trim().isNotEmpty) ...[
                const SizedBox(height: 9),
                _reviewInfo('About the farm', [
                  _aboutController.text.trim(),
                ], Icons.notes_rounded),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _reviewInfo(String title, List<String> values, IconData icon) =>
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F8F2),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: const Color(0xFFD2E1D0)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: _leafy, size: 19),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title.toUpperCase(),
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 7,
                    runSpacing: 4,
                    children: values
                        .map(
                          (value) => Text(
                            value,
                            style: const TextStyle(
                              color: _ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        )
                        .toList(growable: false),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _profilePanel({
    required String title,
    required String subtitle,
    required IconData icon,
    required Widget child,
  }) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: _panel,
      borderRadius: BorderRadius.circular(19),
      border: Border.all(color: const Color(0xFF91B39A), width: 1.1),
      boxShadow: const [
        BoxShadow(
          color: Color(0x16063724),
          blurRadius: 13,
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
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFFD5EACF),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: _forest, size: 22),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 12,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        child,
      ],
    ),
  );

  Widget _fieldLabel(String text, {bool required = false}) => RichText(
    text: TextSpan(
      text: text,
      style: const TextStyle(
        color: _ink,
        fontSize: 13,
        fontWeight: FontWeight.w800,
      ),
      children: [
        if (required)
          const TextSpan(
            text: ' *',
            style: TextStyle(color: Color(0xFFB94735)),
          ),
      ],
    ),
  );

  Widget _textField({
    required TextEditingController controller,
    required String label,
    String? hint,
    IconData? icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    int maxLines = 1,
  }) => TextFormField(
    controller: controller,
    keyboardType: keyboardType,
    validator: validator,
    maxLines: maxLines,
    style: const TextStyle(color: _ink, fontSize: 14),
    decoration: _decoration(label, hint: hint, icon: icon),
  );

  Widget _dropdown({
    required String label,
    required String? value,
    required List<String> options,
    required ValueChanged<String?> onChanged,
    IconData? icon,
    String? Function(String?)? validator,
  }) => DropdownButtonFormField<String>(
    initialValue: value,
    isExpanded: true,
    menuMaxHeight: 350,
    dropdownColor: const Color(0xFFE7F1E5),
    style: const TextStyle(color: _ink, fontSize: 14),
    decoration: _decoration(label, icon: icon),
    items: options
        .map(
          (option) => DropdownMenuItem(
            value: option,
            child: Text(option, overflow: TextOverflow.ellipsis),
          ),
        )
        .toList(growable: false),
    onChanged: onChanged,
    validator: validator,
  );

  InputDecoration _decoration(String label, {String? hint, IconData? icon}) =>
      InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: icon == null ? null : Icon(icon, color: _leafy, size: 20),
        filled: true,
        fillColor: _fieldFill,
        labelStyle: const TextStyle(color: _muted),
        floatingLabelStyle: const TextStyle(color: _forest),
        hintStyle: const TextStyle(color: _muted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 13,
          vertical: 14,
        ),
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
          borderSide: const BorderSide(color: _leafy, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Color(0xFFB94735)),
        ),
      );

  Widget _choiceGroup({
    required String title,
    required List<String> values,
    required String? selected,
    required ValueChanged<String> onSelected,
    String? error,
    bool required = false,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _fieldLabel(title, required: required),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 7,
        children: values
            .map(
              (value) => ChoiceChip(
                label: Text(value),
                selected: selected == value,
                onSelected: (_) => onSelected(value),
                selectedColor: _leafy,
                backgroundColor: const Color(0xFFE7F1E5),
                labelStyle: TextStyle(
                  color: selected == value ? Colors.white : _muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
                side: BorderSide(
                  color: selected == value ? _leafy : const Color(0xFF9BB79D),
                ),
              ),
            )
            .toList(growable: false),
      ),
      if (error != null) ...[
        const SizedBox(height: 4),
        Text(
          error,
          style: const TextStyle(color: Color(0xFFAA4438), fontSize: 12),
        ),
      ],
    ],
  );

  Widget _actions() {
    final primaryButton = FilledButton.icon(
      onPressed: _step == 0
          ? _continueToFarm
          : _step == 1
          ? _reviewProfile
          : _publishProfile,
      icon: Icon(
        _step == 2 ? Icons.publish_rounded : Icons.arrow_forward_rounded,
        size: 18,
      ),
      label: Text(
        _step == 0
            ? 'Save & Continue'
            : _step == 1
            ? 'Review profile'
            : 'Publish Profile',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      style: FilledButton.styleFrom(
        backgroundColor: _leafy,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
      ),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: const Color(0xF1EAF3E5),
        border: Border(top: BorderSide(color: _leafy.withValues(alpha: .28))),
      ),
      child: Row(
        children: [
          if (_step == 0)
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _saveDraft,
                icon: const Icon(Icons.save_outlined, size: 17),
                label: const Text('Save draft'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _forest,
                  side: const BorderSide(color: _leafy),
                  minimumSize: const Size(0, 48),
                  textStyle: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            )
          else
            OutlinedButton(
              onPressed: () => setState(() => _step--),
              style: OutlinedButton.styleFrom(
                foregroundColor: _forest,
                side: const BorderSide(color: _leafy),
                minimumSize: const Size(68, 48),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: const Text('Back'),
            ),
          const SizedBox(width: 8),
          if (_step == 2) ...[
            OutlinedButton(
              onPressed: () => setState(() => _step = 0),
              style: OutlinedButton.styleFrom(
                foregroundColor: _forest,
                side: const BorderSide(color: _leafy),
                minimumSize: const Size(64, 48),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: const Text('Edit'),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(child: primaryButton),
        ],
      ),
    );
  }

  void _continueToFarm() {
    if (!_personalFormKey.currentState!.validate()) return;
    setState(() => _step = 1);
  }

  void _reviewProfile() {
    final valid = _farmFormKey.currentState!.validate();
    setState(() {
      _cropError = _selectedCrops.isEmpty ? 'Select at least one crop' : null;
      _cultivationError = _cultivation == null
          ? 'Choose a cultivation type'
          : null;
      _fpoError = _hasFpo == null ? 'Choose Yes or No' : null;
      _storageError = _hasStorage == null ? 'Choose a storage option' : null;
    });
    if (!valid ||
        _selectedCrops.isEmpty ||
        _cultivation == null ||
        _hasFpo == null ||
        _hasStorage == null) {
      return;
    }
    setState(() => _step = 2);
  }

  void _saveDraft() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Draft details are kept while this profile is open.'),
        backgroundColor: _forest,
      ),
    );
  }

  Future<void> _publishProfile() async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.verified_user_outlined, color: _leafy, size: 38),
        title: const Text('Profile details complete'),
        content: const Text(
          'Your farmer profile is ready to review. A profile publishing '
          'service is not connected yet, so your details have not been sent.',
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
            style: FilledButton.styleFrom(backgroundColor: _leafy),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}
