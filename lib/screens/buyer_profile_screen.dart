import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../data/crop_catalog.dart';
import '../data/maharashtra_locations.dart';

const _buyerGreen = Color(0xFF078B78);
const _buyerDark = Color(0xFF075A43);
const _buyerInk = Color(0xFF173B39);
const _buyerMuted = Color(0xFF52706D);
const _buyerCard = Color(0xF5FFFFFF);

class BuyerProfileScreen extends StatefulWidget {
  const BuyerProfileScreen({super.key});

  @override
  State<BuyerProfileScreen> createState() => _BuyerProfileScreenState();
}

class _BuyerProfileScreenState extends State<BuyerProfileScreen> {
  final _identityKey = GlobalKey<FormState>();
  final _locationKey = GlobalKey<FormState>();
  final _business = TextEditingController();
  final _contact = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _gstin = TextEditingController();
  final _address = TextEditingController();
  final _city = TextEditingController();
  final _pin = TextEditingController();
  final _procurementLocation = TextEditingController();
  final _cropSearch = TextEditingController();
  final Set<String> _crops = {};
  final Set<String> _regions = {};

  int _step = 0;
  String? _buyerType;
  String? _district;
  String? _cropError;
  bool _gstFormatChecked = false;

  @override
  void dispose() {
    _business.dispose();
    _contact.dispose();
    _email.dispose();
    _phone.dispose();
    _gstin.dispose();
    _address.dispose();
    _city.dispose();
    _pin.dispose();
    _procurementLocation.dispose();
    _cropSearch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFE7FBF9),
    body: Stack(
      fit: StackFit.expand,
      children: [
        ImageFiltered(
          imageFilter: ui.ImageFilter.blur(sigmaX: .25, sigmaY: .25),
          child: Image.asset(
            'assets/images/background2.png',
            fit: BoxFit.cover,
          ),
        ),
        const ColoredBox(color: Color(0x18FFFFFF)),
        SafeArea(
          child: Column(
            children: [
              _topBar(),
              Expanded(
                child: ListView(
                  key: const ValueKey('buyer-profile-scroll'),
                  padding: const EdgeInsets.fromLTRB(17, 7, 17, 18),
                  children: [
                    _heading(),
                    const SizedBox(height: 12),
                    _progress(),
                    const SizedBox(height: 12),
                    if (_step == 0) _identityStep(),
                    if (_step == 1) _locationStep(),
                    if (_step == 2) _sourcingStep(),
                    if (_step == 3) _reviewStep(),
                  ],
                ),
              ),
              _footer(),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _topBar() => Padding(
    padding: const EdgeInsets.fromLTRB(9, 2, 15, 0),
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
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _buyerDark),
        ),
        const Expanded(
          child: Column(
            children: [
              Text(
                'FARMPiK',
                style: TextStyle(
                  color: _buyerDark,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
              Text(
                'Market Intelligence',
                style: TextStyle(
                  color: _buyerInk,
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const Icon(Icons.notifications_none_rounded, color: _buyerDark),
        const SizedBox(width: 11),
        CircleAvatar(
          radius: 17,
          backgroundColor: const Color(0xFFFFE6B9),
          child: Text(
            _initials(_business.text),
            style: const TextStyle(
              color: _buyerInk,
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _heading() => Column(
    children: [
      const Text(
        'Complete your profile',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: _buyerInk,
          fontSize: 23,
          fontWeight: FontWeight.w900,
        ),
      ),
      const SizedBox(height: 5),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFF9CEDE0),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Text(
          'BUYER',
          style: TextStyle(
            color: _buyerDark,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: .5,
          ),
        ),
      ),
    ],
  );

  Widget _progress() {
    const labels = [
      'Business\nIdentity',
      'Business\nLocation',
      'Sourcing\nProfile',
      'Review &\nPublish',
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(9, 12, 9, 10),
      decoration: BoxDecoration(
        color: _buyerCard,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _buyerGreen.withValues(alpha: .18)),
      ),
      child: Row(
        children: [
          for (var index = 0; index < labels.length; index++) ...[
            Expanded(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: index <= _step
                        ? _buyerGreen
                        : const Color(0xFFD8EFEB),
                    child: Text(
                      index < _step ? '✓' : '${index + 1}',
                      style: TextStyle(
                        color: index <= _step ? Colors.white : _buyerMuted,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    labels[index],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: index == _step ? _buyerDark : _buyerMuted,
                      fontSize: 9,
                      height: 1.1,
                      fontWeight: index == _step
                          ? FontWeight.w800
                          : FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _identityStep() => Form(
    key: _identityKey,
    child: _panel(
      title: 'Business Identity',
      subtitle: 'Tell us about your organization.',
      icon: Icons.business_outlined,
      child: Column(
        children: [
          _textField(
            _business,
            'Business / Organization Name',
            hint: 'Enter registered business name',
            required: true,
          ),
          const SizedBox(height: 10),
          _dropdown(
            label: 'Buyer Type',
            value: _buyerType,
            hint: 'Select buyer type',
            options: const [
              'Food processor',
              'Wholesaler',
              'Retailer',
              'Exporter',
              'Trader',
              'Institution / HORECA',
              'Other',
            ],
            validator: (value) => value == null ? 'Select buyer type' : null,
            onChanged: (value) => setState(() => _buyerType = value),
          ),
          const SizedBox(height: 10),
          _textField(
            _contact,
            'Contact Person Name',
            hint: 'Enter contact person name',
            required: true,
          ),
          const SizedBox(height: 10),
          _textField(
            _email,
            'Email Address',
            hint: 'Enter business email',
            keyboardType: TextInputType.emailAddress,
            required: true,
            validator: (value) {
              final email = value?.trim() ?? '';
              return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)
                  ? null
                  : 'Enter a valid email address';
            },
          ),
          const SizedBox(height: 10),
          _textField(
            _phone,
            'Phone Number',
            hint: '+91  Enter phone number',
            keyboardType: TextInputType.phone,
            required: true,
            validator: (value) {
              final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
              return digits.length >= 10 ? null : 'Enter a valid phone number';
            },
          ),
          const SizedBox(height: 10),
          _textField(
            _gstin,
            'GSTIN (optional)',
            hint: 'e.g. 27AAAAA0000A1Z5',
            textCapitalization: TextCapitalization.characters,
            validator: (value) {
              if (value == null || value.trim().isEmpty) return null;
              return RegExp(r'^\d{2}[A-Z]{5}\d{4}[A-Z][A-Z0-9]Z[A-Z0-9]$')
                      .hasMatch(value.trim().toUpperCase())
                  ? null
                  : 'Enter a valid GSTIN format';
            },
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _checkGstin,
            style: OutlinedButton.styleFrom(
              foregroundColor: _buyerGreen,
              side: const BorderSide(color: _buyerGreen),
              minimumSize: const Size.fromHeight(42),
            ),
            child: Text(
              _gstFormatChecked ? 'GSTIN format checked' : 'Check GSTIN format',
            ),
          ),
        ],
      ),
    ),
  );

  Widget _locationStep() => Form(
    key: _locationKey,
    child: _panel(
      title: 'Business Location',
      subtitle: 'Keep your registered and procurement locations clear.',
      icon: Icons.location_on_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _miniHeading('Registered Address'),
          const SizedBox(height: 9),
          _textField(
            _address,
            'Address',
            hint: 'Enter registered address',
            required: true,
          ),
          const SizedBox(height: 10),
          _dropdown(
            label: 'State',
            value: 'Maharashtra',
            hint: '',
            options: const ['Maharashtra'],
            onChanged: (_) {},
          ),
          const SizedBox(height: 10),
          _dropdown(
            label: 'District',
            value: _district,
            hint: 'Select district',
            options: maharashtraDistricts
                .where((district) => district != 'Other')
                .toList(growable: false),
            validator: (value) => value == null ? 'Select district' : null,
            onChanged: (value) => setState(() => _district = value),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _textField(
                  _city,
                  'City / Town',
                  hint: 'Enter city or town',
                  required: true,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _textField(
                  _pin,
                  'PIN Code',
                  hint: '6-digit PIN',
                  keyboardType: TextInputType.number,
                  required: true,
                  validator: (value) =>
                      RegExp(r'^\d{6}$').hasMatch(value?.trim() ?? '')
                      ? null
                      : 'Enter a 6-digit PIN',
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          _miniHeading('Operating / Procurement Location'),
          const SizedBox(height: 5),
          const Text(
            'Main location where you source or receive produce.',
            style: TextStyle(color: _buyerMuted, fontSize: 11),
          ),
          const SizedBox(height: 9),
          _textField(
            _procurementLocation,
            'Procurement location',
            hint: 'Search village, town or market',
            icon: Icons.search_rounded,
            required: true,
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _showInfo(
              'Live location',
              'Location services are not connected in this profile form. Enter '
                  'your procurement location above.',
            ),
            icon: const Icon(Icons.my_location_rounded),
            label: const Text('Use live location'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _buyerGreen,
              side: const BorderSide(color: _buyerGreen),
              minimumSize: const Size.fromHeight(42),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _sourcingStep() {
    final search = _cropSearch.text.trim().toLowerCase();
    final categories = cropCategories.where(
      (category) =>
          category != 'All' &&
          cropCatalog.any(
            (crop) =>
                crop.category == category &&
                (search.isEmpty || crop.name.toLowerCase().contains(search)),
          ),
    );
    return _panel(
      title: 'Sourcing Profile',
      subtitle: 'Select the produce and regions you usually source from.',
      icon: Icons.layers_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _fieldLabel('What produce do you usually source?', required: true),
          const SizedBox(height: 8),
          TextField(
            controller: _cropSearch,
            onChanged: (_) => setState(() {}),
            decoration: _decoration(
              'Search crops',
              hint: 'Search crops',
              icon: Icons.search_rounded,
            ),
          ),
          const SizedBox(height: 8),
          for (final category in categories)
            Theme(
              data: Theme.of(context).copyWith(
                dividerColor: Colors.transparent,
                splashColor: _buyerGreen.withValues(alpha: .08),
              ),
              child: Material(
                type: MaterialType.transparency,
                child: ExpansionTile(
                  key: ValueKey('buyer-crops-$category-$search'),
                  initiallyExpanded: search.isNotEmpty,
                  tilePadding: const EdgeInsets.symmetric(horizontal: 5),
                  title: Text(
                    category,
                    style: const TextStyle(
                      color: _buyerInk,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 2,
                      children: [
                        for (final crop in cropCatalog.where(
                          (crop) =>
                              crop.category == category &&
                              (search.isEmpty ||
                                  crop.name.toLowerCase().contains(search)),
                        ))
                          FilterChip(
                            label: Text(crop.name),
                            selected: _crops.contains(crop.name),
                            onSelected: (selected) => setState(() {
                              selected
                                  ? _crops.add(crop.name)
                                  : _crops.remove(crop.name);
                              _cropError = null;
                            }),
                            backgroundColor: Colors.white,
                            selectedColor: const Color(0xFFB8EEE3),
                            checkmarkColor: _buyerDark,
                            labelStyle: TextStyle(
                              color: _buyerInk,
                              fontSize: 11,
                              fontWeight: _crops.contains(crop.name)
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                            side: const BorderSide(color: Color(0xFFABDCD4)),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          if (_cropError != null)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(
                _cropError!,
                style: const TextStyle(color: Color(0xFFB33B32), fontSize: 12),
              ),
            ),
          if (_crops.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '${_crops.length} commodities selected',
              style: const TextStyle(
                color: _buyerGreen,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
          const SizedBox(height: 16),
          _fieldLabel('Preferred sourcing regions'),
          const SizedBox(height: 5),
          const Text(
            'Select any Maharashtra districts that apply.',
            style: TextStyle(color: _buyerMuted, fontSize: 11),
          ),
          const SizedBox(height: 7),
          Wrap(
            spacing: 5,
            runSpacing: 0,
            children: [
              for (final district in maharashtraDistricts.where(
                (item) => item != 'Other',
              ))
                FilterChip(
                  label: Text(district),
                  selected: _regions.contains(district),
                  onSelected: (selected) => setState(() {
                    selected
                        ? _regions.add(district)
                        : _regions.remove(district);
                  }),
                  backgroundColor: Colors.white,
                  selectedColor: const Color(0xFFB8EEE3),
                  labelStyle: const TextStyle(
                    color: _buyerInk,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                  side: const BorderSide(color: Color(0xFFABDCD4)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _reviewStep() => _panel(
    title: 'Review & Publish',
    subtitle: 'Review the business profile before continuing.',
    icon: Icons.fact_check_outlined,
    child: Column(
      children: [
        _reviewRow('Business', _business.text.trim(), Icons.business_outlined),
        _reviewRow('Buyer type', _buyerType ?? '', Icons.storefront_outlined),
        _reviewRow(
          'Registered location',
          '${_city.text.trim()}, ${_district ?? ''}, Maharashtra',
          Icons.location_on_outlined,
        ),
        _reviewRow(
          'Procurement location',
          _procurementLocation.text.trim(),
          Icons.local_shipping_outlined,
        ),
        _reviewRow(
          'Usual commodities',
          _crops.isEmpty ? 'Not selected' : '${_crops.length} selected',
          Icons.grass_outlined,
        ),
        if (_regions.isNotEmpty)
          _reviewRow(
            'Sourcing regions',
            _regions.join(', '),
            Icons.map_outlined,
          ),
        if (_gstin.text.trim().isNotEmpty)
          _reviewRow(
            'GSTIN',
            _gstin.text.trim().toUpperCase(),
            Icons.verified_outlined,
          ),
        const SizedBox(height: 8),
        const Text(
          'This is a local profile preview. Details are not sent to a service.',
          style: TextStyle(color: _buyerMuted, fontSize: 11),
        ),
      ],
    ),
  );

  Widget _footer() => Container(
    padding: const EdgeInsets.fromLTRB(13, 9, 13, 11),
    decoration: BoxDecoration(
      color: const Color(0xF2F4FFFC),
      border: Border(top: BorderSide(color: _buyerGreen.withValues(alpha: .2))),
    ),
    child: Row(
      children: [
        if (_step == 0)
          Expanded(
            child: OutlinedButton(
              onPressed: _saveDraft,
              style: OutlinedButton.styleFrom(
                foregroundColor: _buyerGreen,
                side: const BorderSide(color: _buyerGreen),
                minimumSize: const Size.fromHeight(46),
              ),
              child: const Text('Save as draft'),
            ),
          )
        else
          OutlinedButton(
            onPressed: () => setState(() => _step--),
            style: OutlinedButton.styleFrom(
              foregroundColor: _buyerGreen,
              side: const BorderSide(color: _buyerGreen),
              minimumSize: const Size(72, 46),
            ),
            child: const Text('Back'),
          ),
        const SizedBox(width: 9),
        Expanded(
          flex: 2,
          child: FilledButton.icon(
            onPressed: _step < 3 ? _continue : _openBuyerHome,
            icon: Icon(
              _step == 3 ? Icons.publish_rounded : Icons.arrow_forward,
            ),
            label: Text(_step == 3 ? 'Publish Profile' : 'Save & Continue'),
            style: FilledButton.styleFrom(
              backgroundColor: _buyerGreen,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(46),
              textStyle: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    ),
  );

  void _continue() {
    if (_step == 0 && !(_identityKey.currentState?.validate() ?? false)) return;
    if (_step == 1 && !(_locationKey.currentState?.validate() ?? false)) return;
    if (_step == 2 && _crops.isEmpty) {
      setState(() => _cropError = 'Select at least one commodity');
      return;
    }
    setState(() => _step++);
  }

  void _saveDraft() => _showInfo(
    'Draft saved for this session',
    'Your details remain available while this profile screen is open.',
  );

  void _checkGstin() {
    final value = _gstin.text.trim();
    if (value.isEmpty) {
      _showInfo('GSTIN is optional', 'Enter a GSTIN to check its format.');
      return;
    }
    final valid = RegExp(r'^\d{2}[A-Z]{5}\d{4}[A-Z][A-Z0-9]Z[A-Z0-9]$')
        .hasMatch(value.toUpperCase());
    setState(() => _gstFormatChecked = valid);
    _showInfo(
      valid ? 'GSTIN format looks valid' : 'Check the GSTIN format',
      valid
          ? 'This checks the format only; government GSTIN verification is not connected.'
          : 'Enter a 15-character GSTIN in the usual format.',
    );
  }

  void _openBuyerHome() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => BuyerHomeScreen(businessName: _business.text.trim()),
      ),
    );
  }

  void _showInfo(String title, String message) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Widget _miniHeading(String text) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: const Color(0xFFCCF3EC),
      borderRadius: BorderRadius.circular(9),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: _buyerDark,
        fontSize: 12,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  Widget _panel({
    required String title,
    required String subtitle,
    required IconData icon,
    required Widget child,
  }) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: _buyerCard,
      borderRadius: BorderRadius.circular(19),
      border: Border.all(color: const Color(0xFFB5E4DD)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x160D766A),
          blurRadius: 14,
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
                color: const Color(0xFFD4F7F1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: _buyerGreen),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: _buyerInk,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: _buyerMuted,
                      fontSize: 11,
                      height: 1.25,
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

  Widget _textField(
    TextEditingController controller,
    String label, {
    String? hint,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
    IconData? icon,
    bool required = false,
    String? Function(String?)? validator,
  }) => TextFormField(
    controller: controller,
    keyboardType: keyboardType,
    textCapitalization: textCapitalization,
    validator:
        validator ??
        (required
            ? (value) =>
                  value == null || value.trim().isEmpty ? 'Enter $label' : null
            : null),
    style: const TextStyle(color: _buyerInk, fontSize: 13),
    decoration: _decoration(label, hint: hint, icon: icon),
  );

  Widget _dropdown({
    required String label,
    required String? value,
    required String hint,
    required List<String> options,
    required ValueChanged<String?> onChanged,
    String? Function(String?)? validator,
  }) => DropdownButtonFormField<String>(
    initialValue: value,
    isExpanded: true,
    menuMaxHeight: 360,
    validator: validator,
    onChanged: onChanged,
    style: const TextStyle(color: _buyerInk, fontSize: 13),
    decoration: _decoration(label),
    items: options
        .map(
          (option) => DropdownMenuItem(
            value: option,
            child: Text(option, overflow: TextOverflow.ellipsis),
          ),
        )
        .toList(growable: false),
    hint: hint.isEmpty
        ? null
        : Text(hint, style: const TextStyle(color: _buyerMuted, fontSize: 13)),
  );

  InputDecoration _decoration(
    String label, {
    String? hint,
    IconData? icon,
  }) => InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: icon == null ? null : Icon(icon, color: _buyerGreen, size: 19),
    filled: true,
    fillColor: const Color(0xFFF4FCFA),
    labelStyle: const TextStyle(color: _buyerMuted, fontSize: 12),
    hintStyle: const TextStyle(color: _buyerMuted, fontSize: 12),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFB7DCD6)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFB7DCD6)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _buyerGreen, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFB33B32)),
    ),
  );

  Widget _fieldLabel(String text, {bool required = false}) => RichText(
    text: TextSpan(
      text: text,
      style: const TextStyle(
        color: _buyerInk,
        fontSize: 13,
        fontWeight: FontWeight.w800,
      ),
      children: [
        if (required)
          const TextSpan(
            text: ' *',
            style: TextStyle(color: Color(0xFFB33B32)),
          ),
      ],
    ),
  );

  Widget _reviewRow(String label, String value, IconData icon) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _buyerGreen, size: 19),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: _buyerMuted, fontSize: 12),
          ),
        ),
        Flexible(
          child: Text(
            value.isEmpty ? 'Not provided' : value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: _buyerInk,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );
}

class BuyerRequirement {
  const BuyerRequirement({
    required this.crop,
    required this.quantity,
    required this.unit,
    required this.grade,
    required this.deliveryCity,
    required this.deliveryDistrict,
    required this.requiredBy,
    required this.summary,
  });

  final String crop;
  final String quantity;
  final String unit;
  final String grade;
  final String deliveryCity;
  final String deliveryDistrict;
  final DateTime requiredBy;
  final String summary;
}

class BuyerHomeScreen extends StatefulWidget {
  const BuyerHomeScreen({super.key, required this.businessName});

  final String businessName;

  @override
  State<BuyerHomeScreen> createState() => _BuyerHomeScreenState();
}

class _BuyerHomeScreenState extends State<BuyerHomeScreen> {
  final List<BuyerRequirement> _requirements = [];

  @override
  Widget build(BuildContext context) => _BuyerBackground(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            _homeHeader(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(17, 5, 17, 18),
                children: [
                  _hero(),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _homeAction(
                          'My Schemes',
                          Icons.account_balance_outlined,
                          onTap: _showSchemes,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: _homeAction(
                          'Add Requirement',
                          Icons.add_circle_outline_rounded,
                          onTap: _addRequirement,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Your requirements',
                    style: TextStyle(
                      color: _buyerDark,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 9),
                  if (_requirements.isEmpty)
                    _emptyRequirements()
                  else
                    for (final requirement in _requirements.reversed)
                      _requirementTile(requirement),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _homeHeader() => Padding(
    padding: const EdgeInsets.fromLTRB(9, 2, 15, 0),
    child: Row(
      children: [
        IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _buyerDark),
        ),
        const Expanded(
          child: Text(
            'FARMPiK',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _buyerDark,
              fontSize: 17,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
          ),
        ),
        const Icon(Icons.notifications_none_rounded, color: _buyerDark),
        const SizedBox(width: 10),
        CircleAvatar(
          radius: 17,
          backgroundColor: const Color(0xFFFFE6B9),
          child: Text(
            _initials(widget.businessName),
            style: const TextStyle(
              color: _buyerInk,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _hero() => SizedBox(
    height: 152,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Color(0xFFF4FFFF)),
          Image.asset(
            'assets/images/buyer.png',
            alignment: Alignment.centerRight,
            fit: BoxFit.cover,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: 210,
              padding: const EdgeInsets.fromLTRB(13, 10, 4, 10),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFF7FFFF), Color(0x00F7FFFF)],
                ),
              ),
              child: const Text(
                'Buyer Requirements',
                style: TextStyle(
                  color: _buyerDark,
                  fontFamily: 'serif',
                  fontSize: 23,
                  height: 1.08,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _homeAction(
    String label,
    IconData icon, {
    required VoidCallback onTap,
  }) => FilledButton.icon(
    onPressed: onTap,
    icon: Icon(icon, size: 18),
    label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    style: FilledButton.styleFrom(
      backgroundColor: const Color(0xFF55BDA8),
      foregroundColor: Colors.white,
      minimumSize: const Size.fromHeight(47),
      padding: const EdgeInsets.symmetric(horizontal: 9),
      textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
    ),
  );

  Widget _emptyRequirements() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 26),
    decoration: BoxDecoration(
      color: _buyerCard,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFB5E4DD)),
    ),
    child: const Column(
      children: [
        Icon(Icons.inventory_2_outlined, color: _buyerGreen, size: 34),
        SizedBox(height: 8),
        Text(
          'No requirements yet',
          style: TextStyle(
            color: _buyerInk,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: 4),
        Text(
          'Create a requirement to see it listed here.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _buyerMuted, fontSize: 12),
        ),
      ],
    ),
  );

  Widget _requirementTile(BuyerRequirement requirement) => Card(
    color: _buyerCard,
    margin: const EdgeInsets.only(bottom: 10),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(17),
      side: const BorderSide(color: Color(0xFFB5E4DD)),
    ),
    child: ListTile(
      leading: const CircleAvatar(
        backgroundColor: Color(0xFFE1F8F3),
        child: Icon(Icons.eco_outlined, color: _buyerGreen),
      ),
      title: Text(
        requirement.crop,
        style: const TextStyle(color: _buyerInk, fontWeight: FontWeight.w900),
      ),
      subtitle: Text(
        '${requirement.quantity} ${requirement.unit} · ${requirement.deliveryCity}',
        style: const TextStyle(color: _buyerMuted),
      ),
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
      onTap: () => _openRequirement(requirement),
    ),
  );

  Future<void> _addRequirement() async {
    final requirement = await Navigator.of(context).push<BuyerRequirement>(
      MaterialPageRoute<BuyerRequirement>(
        builder: (_) =>
            BuyerRequirementScreen(businessName: widget.businessName),
      ),
    );
    if (requirement != null && mounted) {
      setState(() => _requirements.add(requirement));
    }
  }

  void _openRequirement(BuyerRequirement requirement) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => BuyerRequirementDetailsScreen(
          requirement: requirement,
          businessName: widget.businessName,
        ),
      ),
    );
  }

  void _showSchemes() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.account_balance_outlined, color: _buyerGreen),
        title: const Text('My Schemes'),
        content: const Text(
          'No schemes are linked to this profile yet. Scheme information will '
          'appear here when available.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class BuyerRequirementScreen extends StatefulWidget {
  const BuyerRequirementScreen({super.key, required this.businessName});

  final String businessName;

  @override
  State<BuyerRequirementScreen> createState() => _BuyerRequirementScreenState();
}

class _BuyerRequirementScreenState extends State<BuyerRequirementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _quantity = TextEditingController();
  final _city = TextEditingController();
  final _summary = TextEditingController();
  String? _category;
  String? _crop;
  String? _unit;
  String? _grade;
  String? _district;
  DateTime? _requiredBy;
  BuyerRequirement? _created;

  List<CropOption> get _categoryCrops => cropCatalog
      .where((crop) => crop.category == _category)
      .toList(growable: false);

  @override
  void dispose() {
    _quantity.dispose();
    _city.dispose();
    _summary.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _BuyerBackground(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            _header(),
            Expanded(
              child: ListView(
                key: const ValueKey('buyer-requirement-scroll'),
                padding: const EdgeInsets.fromLTRB(17, 5, 17, 18),
                children: [
                  _hero(),
                  const SizedBox(height: 12),
                  if (_created == null) _formPanel() else _preview(),
                ],
              ),
            ),
            _footer(),
          ],
        ),
      ),
    ),
  );

  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(9, 2, 15, 0),
    child: Row(
      children: [
        IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _buyerDark),
        ),
        const Expanded(
          child: Text(
            'FARMPiK',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _buyerDark,
              fontSize: 17,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
          ),
        ),
        const Icon(Icons.notifications_none_rounded, color: _buyerDark),
        const SizedBox(width: 10),
        CircleAvatar(
          radius: 17,
          backgroundColor: const Color(0xFFFFE6B9),
          child: Text(
            _initials(widget.businessName),
            style: const TextStyle(
              color: _buyerInk,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _hero() => SizedBox(
    height: 130,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(19),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Color(0xFFF4FFFF)),
          Image.asset(
            'assets/images/buyer.png',
            alignment: Alignment.centerRight,
            fit: BoxFit.cover,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: 205,
              padding: const EdgeInsets.only(left: 14),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFF7FFFF), Color(0x00F7FFFF)],
                ),
              ),
              child: const Text(
                'Create a buyer requirement',
                style: TextStyle(
                  color: _buyerDark,
                  fontFamily: 'serif',
                  fontSize: 20,
                  height: 1.1,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _formPanel() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: _buyerCard,
      borderRadius: BorderRadius.circular(19),
      border: Border.all(color: const Color(0xFFB5E4DD)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x160D766A),
          blurRadius: 13,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Requirement details',
            style: TextStyle(
              color: _buyerInk,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'Add the produce and delivery details you need.',
            style: TextStyle(color: _buyerMuted, fontSize: 12),
          ),
          const SizedBox(height: 14),
          _requirementDropdown(
            'Crop category',
            _category,
            cropCategories.where((item) => item != 'All').toList(),
            'Select category',
            (value) => setState(() {
              _category = value;
              _crop = null;
            }),
            validator: (value) => value == null ? 'Select a category' : null,
          ),
          const SizedBox(height: 11),
          _requirementDropdown(
            'Crop',
            _crop,
            _categoryCrops.map((crop) => crop.name).toList(),
            'Select crop',
            (value) => setState(() => _crop = value),
            validator: (value) => value == null ? 'Select a crop' : null,
            enabled: _category != null,
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: _requirementField(
                  _quantity,
                  'Quantity',
                  hint: 'Enter quantity',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) {
                    final amount = double.tryParse(value?.trim() ?? '');
                    return amount != null && amount.isFinite && amount > 0
                        ? null
                        : 'Enter quantity';
                  },
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                flex: 2,
                child: _requirementDropdown(
                  'Unit',
                  _unit,
                  const ['Kg', 'Quintal', 'MT', 'Tonnes', 'Crates'],
                  'Unit',
                  (value) => setState(() => _unit = value),
                  validator: (value) => value == null ? 'Select unit' : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          _requirementDropdown(
            'Quality grade',
            _grade,
            const ['Grade A', 'Grade B', 'Grade C', 'Any grade'],
            'Select grade',
            (value) => setState(() => _grade = value),
            validator: (value) => value == null ? 'Select grade' : null,
          ),
          const SizedBox(height: 14),
          const Text(
            'Delivery location',
            style: TextStyle(
              color: _buyerDark,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 9),
          _requirementDropdown(
            'District',
            _district,
            maharashtraDistricts
                .where((district) => district != 'Other')
                .toList(),
            'Select district',
            (value) => setState(() => _district = value),
            validator: (value) =>
                value == null ? 'Select delivery district' : null,
          ),
          const SizedBox(height: 11),
          _requirementField(
            _city,
            'City / Town',
            hint: 'Enter delivery city or town',
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Enter delivery city or town'
                : null,
          ),
          const SizedBox(height: 11),
          InkWell(
            onTap: _selectDate,
            borderRadius: BorderRadius.circular(12),
            child: InputDecorator(
              decoration: _requirementDecoration(
                'Required by',
                suffix: const Icon(Icons.calendar_month_outlined),
              ),
              child: Text(
                _requiredBy == null
                    ? 'Select required-by date'
                    : _formatDate(_requiredBy!),
                style: TextStyle(
                  color: _requiredBy == null ? _buyerMuted : _buyerInk,
                  fontSize: 13,
                ),
              ),
            ),
          ),
          if (_requiredBy == null)
            const Padding(
              padding: EdgeInsets.only(top: 4, left: 10),
              child: Text(
                'Select a delivery date',
                style: TextStyle(color: _buyerMuted, fontSize: 10),
              ),
            ),
          const SizedBox(height: 11),
          _requirementField(
            _summary,
            'Requirement summary (optional)',
            hint: 'Add handling or delivery instructions',
            maxLines: 3,
          ),
        ],
      ),
    ),
  );

  Widget _preview() {
    final requirement = _created!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: _buyerCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFB5E4DD)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x160D766A),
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
                  const Expanded(
                    child: Text(
                      'Requirement preview',
                      style: TextStyle(
                        color: _buyerDark,
                        fontFamily: 'serif',
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDDF8D9),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Draft',
                      style: TextStyle(
                        color: _buyerDark,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _detailRow('Crop', requirement.crop, Icons.eco_outlined),
              _detailRow(
                'Buyer',
                widget.businessName,
                Icons.business_outlined,
                highlight: true,
              ),
              _detailRow(
                'Quantity',
                '${requirement.quantity} ${requirement.unit}',
                Icons.inventory_2_outlined,
              ),
              _detailRow(
                'Grade',
                requirement.grade,
                Icons.workspace_premium_outlined,
              ),
              _detailRow(
                'Delivery',
                '${requirement.deliveryCity}, ${requirement.deliveryDistrict}',
                Icons.location_on_outlined,
              ),
              _detailRow(
                'Required by',
                _formatDate(requirement.requiredBy),
                Icons.event_available_outlined,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _buyerCard,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: const Color(0xFFB5E4DD)),
          ),
          child: Row(
            children: [
              const Icon(Icons.article_outlined, color: _buyerGreen, size: 27),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Requirement summary',
                      style: TextStyle(
                        color: _buyerDark,
                        fontFamily: 'serif',
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      requirement.summary.isEmpty
                          ? '${requirement.quantity} ${requirement.unit} '
                                '${requirement.crop} for delivery in '
                                '${requirement.deliveryCity}.'
                          : requirement.summary,
                      style: const TextStyle(color: _buyerInk, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Preview only. This requirement has not been published.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _buyerMuted, fontSize: 11),
        ),
      ],
    );
  }

  Widget _detailRow(
    String label,
    String value,
    IconData icon, {
    bool highlight = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Container(
      padding: EdgeInsets.symmetric(
        horizontal: highlight ? 10 : 4,
        vertical: highlight ? 9 : 5,
      ),
      decoration: BoxDecoration(
        color: highlight ? const Color(0xFFEAF9F3) : Colors.transparent,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          Icon(icon, color: _buyerGreen, size: 21),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: _buyerMuted, fontSize: 12),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Colors.black87,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _footer() => Container(
    padding: const EdgeInsets.fromLTRB(15, 9, 15, 11),
    decoration: BoxDecoration(
      color: const Color(0xF2F4FFFC),
      border: Border(top: BorderSide(color: _buyerGreen.withValues(alpha: .2))),
    ),
    child: _created == null
        ? FilledButton.icon(
            onPressed: _createRequirement,
            icon: const Icon(Icons.check_circle_outline_rounded),
            label: const Text('Create Requirement'),
            style: FilledButton.styleFrom(
              backgroundColor: _buyerGreen,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(49),
              textStyle: const TextStyle(fontWeight: FontWeight.w900),
            ),
          )
        : Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _saveRequirement,
                  icon: const Icon(Icons.bookmark_border_rounded),
                  label: const Text('Save Requirement'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _buyerDark,
                    side: const BorderSide(color: _buyerGreen),
                    minimumSize: const Size.fromHeight(49),
                    textStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _finish,
                  icon: const Icon(Icons.done_rounded),
                  label: const Text('Done'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _buyerGreen,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(49),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
  );

  Widget _requirementDropdown(
    String label,
    String? value,
    List<String> options,
    String hint,
    ValueChanged<String?> onChanged, {
    String? Function(String?)? validator,
    bool enabled = true,
  }) => DropdownButtonFormField<String>(
    initialValue: value,
    isExpanded: true,
    menuMaxHeight: 360,
    validator: validator,
    onChanged: enabled ? onChanged : null,
    style: const TextStyle(color: _buyerInk, fontSize: 13),
    decoration: _requirementDecoration(label),
    hint: Text(hint, style: const TextStyle(color: _buyerMuted, fontSize: 12)),
    items: options
        .map(
          (item) => DropdownMenuItem(
            value: item,
            child: Text(item, overflow: TextOverflow.ellipsis),
          ),
        )
        .toList(growable: false),
  );

  Widget _requirementField(
    TextEditingController controller,
    String label, {
    String? hint,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    int maxLines = 1,
  }) => TextFormField(
    controller: controller,
    keyboardType: keyboardType,
    validator: validator,
    maxLines: maxLines,
    style: const TextStyle(color: _buyerInk, fontSize: 13),
    decoration: _requirementDecoration(label, hint: hint),
  );

  InputDecoration _requirementDecoration(
    String label, {
    String? hint,
    Widget? suffix,
  }) => InputDecoration(
    labelText: label,
    hintText: hint,
    suffixIcon: suffix,
    filled: true,
    fillColor: const Color(0xFFF4FCFA),
    labelStyle: const TextStyle(color: _buyerMuted, fontSize: 12),
    hintStyle: const TextStyle(color: _buyerMuted, fontSize: 12),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFB7DCD6)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFB7DCD6)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _buyerGreen, width: 1.5),
    ),
  );

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _requiredBy ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme
              .copyWith(primary: _buyerGreen, onPrimary: Colors.white),
        ),
        child: child!,
      ),
    );
    if (selected != null && mounted) setState(() => _requiredBy = selected);
  }

  void _createRequirement() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_requiredBy == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a required-by date.')),
      );
      return;
    }
    setState(() {
      _created = BuyerRequirement(
        crop: _crop!,
        quantity: _quantity.text.trim(),
        unit: _unit!,
        grade: _grade!,
        deliveryCity: _city.text.trim(),
        deliveryDistrict: _district!,
        requiredBy: _requiredBy!,
        summary: _summary.text.trim(),
      );
    });
  }

  void _saveRequirement() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Requirement saved on this screen only; it is not published.',
        ),
      ),
    );
  }

  void _finish() => Navigator.pop(context, _created);
}

class BuyerRequirementDetailsScreen extends StatefulWidget {
  const BuyerRequirementDetailsScreen({
    super.key,
    required this.requirement,
    required this.businessName,
  });

  final BuyerRequirement requirement;
  final String businessName;

  @override
  State<BuyerRequirementDetailsScreen> createState() =>
      _BuyerRequirementDetailsScreenState();
}

class _BuyerRequirementDetailsScreenState
    extends State<BuyerRequirementDetailsScreen> {
  bool _saved = false;

  @override
  Widget build(BuildContext context) => _BuyerBackground(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 2, 14, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: _buyerDark,
                    ),
                  ),
                  const Expanded(
                    child: Text(
                      'FARMPiK',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _buyerDark,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.notifications_none_rounded,
                    color: _buyerDark,
                  ),
                  const SizedBox(width: 10),
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: const Color(0xFFFFE6B9),
                    child: Text(_initials(widget.businessName)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(17, 8, 17, 18),
                children: [
                  const Text(
                    'Buyer Requirements',
                    style: TextStyle(
                      color: _buyerDark,
                      fontFamily: 'serif',
                      fontSize: 27,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _detailCard(),
                  const SizedBox(height: 12),
                  _summaryCard(),
                ],
              ),
            ),
            _actions(),
          ],
        ),
      ),
    ),
  );

  Widget _detailCard() {
    final requirement = widget.requirement;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _buyerCard,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: const Color(0xFFB5E4DD)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x180D766A),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Requirement',
                  style: TextStyle(
                    color: _buyerDark,
                    fontFamily: 'serif',
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFDDF8D9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Draft',
                  style: TextStyle(
                    color: _buyerDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _row('Crop', requirement.crop, Icons.eco_outlined),
          _row(
            'Buyer',
            widget.businessName,
            Icons.business_outlined,
            shade: true,
          ),
          _row(
            'Quantity',
            '${requirement.quantity} ${requirement.unit}',
            Icons.inventory_2_outlined,
          ),
          _row('Grade', requirement.grade, Icons.workspace_premium_outlined),
          _row(
            'Delivery',
            '${requirement.deliveryCity}, ${requirement.deliveryDistrict}',
            Icons.location_on_outlined,
          ),
          _row(
            'Required by',
            _formatDate(requirement.requiredBy),
            Icons.event_available_outlined,
          ),
        ],
      ),
    );
  }

  Widget _row(
    String label,
    String value,
    IconData icon, {
    bool shade = false,
  }) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: shade ? 9 : 3,
      vertical: shade ? 8 : 9,
    ),
    decoration: BoxDecoration(
      color: shade ? const Color(0xFFEAF9F3) : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      border: shade
          ? null
          : const Border(bottom: BorderSide(color: Color(0xFFE1E9E7))),
    ),
    child: Row(
      children: [
        Icon(icon, color: _buyerGreen, size: 20),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: _buyerMuted, fontSize: 12),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: Colors.black87,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _summaryCard() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: _buyerCard,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFB5E4DD)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.article_outlined, color: _buyerGreen, size: 26),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Requirement summary',
                style: TextStyle(
                  color: _buyerDark,
                  fontFamily: 'serif',
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.requirement.summary.isEmpty
                    ? '${widget.requirement.quantity} '
                          '${widget.requirement.unit} ${widget.requirement.crop} '
                          'for delivery in ${widget.requirement.deliveryCity}.'
                    : widget.requirement.summary,
                style: const TextStyle(color: _buyerInk, fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _actions() => Container(
    padding: const EdgeInsets.fromLTRB(15, 9, 15, 11),
    decoration: BoxDecoration(
      color: const Color(0xF2F4FFFC),
      border: Border(top: BorderSide(color: _buyerGreen.withValues(alpha: .2))),
    ),
    child: Column(
      children: [
        FilledButton.icon(
          onPressed: _showOfferInfo,
          icon: const Icon(Icons.send_outlined),
          label: const Text('Submit Offer'),
          style: FilledButton.styleFrom(
            backgroundColor: _buyerGreen,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(49),
            textStyle: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
        const SizedBox(height: 7),
        OutlinedButton.icon(
          onPressed: () => setState(() => _saved = !_saved),
          icon: Icon(_saved ? Icons.bookmark : Icons.bookmark_border_rounded),
          label: Text(_saved ? 'Requirement Saved' : 'Save Requirement'),
          style: OutlinedButton.styleFrom(
            foregroundColor: _buyerDark,
            side: const BorderSide(color: _buyerGreen),
            minimumSize: const Size.fromHeight(46),
            textStyle: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    ),
  );

  void _showOfferInfo() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Submit offer'),
        content: const Text(
          'Offer submission is a farmer-side action and is not connected in '
          'this buyer profile preview.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _BuyerBackground extends StatelessWidget {
  const _BuyerBackground({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Image.asset('assets/images/background2.png', fit: BoxFit.cover),
      child,
    ],
  );
}

String _initials(String value) {
  final parts = value
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .take(2)
      .toList(growable: false);
  return parts.isEmpty
      ? 'B'
      : parts.map((part) => part[0].toUpperCase()).join();
}

String _formatDate(DateTime date) =>
    '${date.day} ${_month(date.month)} ${date.year}';

String _month(int month) => const [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
][month - 1];
