import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/crop_catalog.dart';
import '../map/widgets/market_route_palette.dart';
import '../map/widgets/market_routes_map_widget.dart';
import '../models/vehicle.dart';
import '../services/api_service.dart';
import '../services/location_service.dart';
import '../widgets/page_background.dart';
import '../widgets/soft_edge_image.dart';
import 'crop_selection_screen.dart';

const _forest = Color(0xFF006B4B);
const _ink = Color(0xFF111512);
const _muted = Color(0xFF5F6562);

DateTime? _parsePriceDate(String value) {
  final isoDate = DateTime.tryParse(value);
  if (isoDate != null) {
    return DateTime(isoDate.year, isoDate.month, isoDate.day);
  }
  final parts = value.split('/');
  if (parts.length != 3) return null;
  final day = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final year = int.tryParse(parts[2]);
  if (day == null || month == null || year == null) return null;
  final date = DateTime(year, month, day);
  if (date.year != year || date.month != month || date.day != day) return null;
  return date;
}

class MarketComparisonScreen extends StatefulWidget {
  const MarketComparisonScreen({super.key, required this.initialCrop});
  final String initialCrop;

  @override
  State<MarketComparisonScreen> createState() => _MarketComparisonScreenState();
}

class _MarketComparisonScreenState extends State<MarketComparisonScreen> {
  late String _crop;
  double _quantity = 55;
  String _vehicle = 'Tractor';
  String _ownership = 'Own';
  String _fuelType = 'diesel';
  bool _loadingResults = false;
  bool _loadingLocation = false;
  String? _marketStatusMessage;
  bool _marketStatusIsEmpty = false;
  FarmLocation? _farmLocation = const FarmLocation(
    latitude: 18.5204,
    longitude: 73.8567,
    source: FarmLocationSource.sample,
  );
  String? _locationError;
  final _marketService = ProfitLossApiService();
  final _locationService = GeolocatorFarmLocationService();
  final _mileageController = TextEditingController(text: '5');
  final _rentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _crop = widget.initialCrop;
  }

  @override
  void dispose() {
    _marketService.close();
    _mileageController.dispose();
    _rentController.dispose();
    super.dispose();
  }

  Future<void> _loadFarmLocation() async {
    setState(() {
      _loadingLocation = true;
      _locationError = null;
    });
    try {
      final location = await _locationService.getCurrentLocation();
      await _marketService.validateFarmLocation(
        latitude: location.latitude,
        longitude: location.longitude,
      );
      if (!mounted) return;
      setState(() => _farmLocation = location);
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst('Bad state: ', '');
      setState(() => _locationError = message);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: _forest),
      );
    } finally {
      if (mounted) setState(() => _loadingLocation = false);
    }
  }

  Future<void> _chooseFarmLocation() async {
    final result = await showDialog<Object>(
      context: context,
      builder: (_) => _FarmLocationDialog(initialLocation: _farmLocation),
    );
    if (!mounted) return;
    if (result is FarmLocation) {
      setState(() {
        _farmLocation = result;
        _locationError = null;
      });
    } else if (result == _FarmLocationDialogAction.useDeviceLocation) {
      await _loadFarmLocation();
    }
  }

  Future<void> _chooseCrop() async {
    final crop = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => CropSelectionScreen(selectedCrop: _crop),
      ),
    );
    if (crop != null && mounted) setState(() => _crop = crop);
  }

  Future<void> _findMarkets() async {
    final location = _farmLocation;
    final mileage = double.tryParse(_mileageController.text.trim());
    final rent = double.tryParse(_rentController.text.trim());
    final isOwn = _ownership == 'Own';
    if (location == null ||
        (isOwn && (mileage == null || mileage <= 0)) ||
        (!isOwn && (rent == null || rent <= 0))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Wait for your location and enter a valid vehicle cost.',
          ),
          backgroundColor: _forest,
        ),
      );
      return;
    }
    setState(() {
      _loadingResults = true;
      _marketStatusMessage = null;
      _marketStatusIsEmpty = false;
    });
    try {
      final result = await _marketService.findBestMarkets(
        crop: _crop.toLowerCase().replaceAll(' ', '_'),
        quantity: _quantity,
        vehicle: _vehicle.toLowerCase(),
        ownership: _ownership.toLowerCase(),
        latitude: location.latitude,
        longitude: location.longitude,
        mileage: isOwn ? mileage : null,
        rentPerKm: isOwn ? null : rent,
        fuelType: isOwn ? (_vehicle == 'Tractor' ? 'diesel' : _fuelType) : null,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        PageRouteBuilder(
          pageBuilder: (_, animation, _) => MarketResultsScreen(
            crop: _crop,
            quantity: _quantity,
            result: result,
            origin: location,
            vehicle: Vehicle(
              type: _vehicle,
              mileageKmPerLitre: isOwn ? mileage : null,
              fuelType: isOwn
                  ? (_vehicle == 'Tractor' ? 'diesel' : _fuelType)
                  : null,
            ),
          ),
          transitionsBuilder: (_, animation, _, child) => FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            ),
            child: SlideTransition(
              position: Tween(
                begin: const Offset(.08, 0),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Bad state: ', '')),
          backgroundColor: _forest,
        ),
      );
      setState(() {
        _marketStatusMessage = error.toString().replaceFirst('Bad state: ', '');
        _marketStatusIsEmpty = error is NoMarketResultsException;
      });
    } finally {
      if (mounted) setState(() => _loadingResults = false);
    }
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: Colors.transparent,
    ),
    child: PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _hero(),
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                      decoration: const BoxDecoration(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(28),
                        ),
                      ),
                      child: _form(),
                    ),
                  ],
                ),
              ),
              if (_loadingResults)
                const _LoadingOverlay(
                  asset: 'assets/video/chart.gif',
                  label: 'Finding the best markets...',
                ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _form() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          const Text(
            'Select Crop',
            style: TextStyle(
              color: _ink,
              fontSize: 25,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Spacer(),
          TextButton(
            onPressed: _chooseCrop,
            child: const Text(
              'See all',
              style: TextStyle(color: _ink, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFE6F1E8),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle_rounded, color: _forest, size: 17),
            const SizedBox(width: 6),
            Text(
              '$_crop selected',
              style: const TextStyle(
                color: _forest,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _cropSelector(),
      const SizedBox(height: 25),
      _quantityControl(),
      const SizedBox(height: 19),
      _locationInputs(),
      const SizedBox(height: 26),
      const Text(
        'Vehicle Type',
        style: TextStyle(
          color: _ink,
          fontSize: 23,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 12),
      _vehicles(),
      const SizedBox(height: 24),
      const Text(
        'Ownership',
        style: TextStyle(
          color: _ink,
          fontSize: 23,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 12),
      Row(
        children: ['Own', 'Rented']
            .map(
              (value) => Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: value == 'Own' ? 10 : 0),
                  child: _choice(
                    value,
                    value == 'Own'
                        ? Icons.key_rounded
                        : Icons.assignment_rounded,
                  ),
                ),
              ),
            )
            .toList(),
      ),
      const SizedBox(height: 20),
      _vehicleCostInputs(),
      const SizedBox(height: 28),
      SizedBox(
        width: double.infinity,
        height: 66,
        child: FilledButton.icon(
          onPressed: _loadingResults ? null : _findMarkets,
          icon: const Icon(Icons.trending_up_rounded),
          label: const Text(
            'Find Best Markets',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          style: FilledButton.styleFrom(
            backgroundColor: _forest,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(35),
            ),
          ),
        ),
      ),
      if (_marketStatusMessage != null) _marketStatusCard(),
    ],
  );

  Widget _marketStatusCard() {
    final isEmpty = _marketStatusIsEmpty;
    final accent = isEmpty ? _forest : const Color(0xFFB54708);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isEmpty ? const Color(0xFFEAF4EA) : const Color(0xFFFFF1E8),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isEmpty ? Icons.storefront_outlined : Icons.error_outline_rounded,
              color: accent,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isEmpty
                        ? 'No live markets found'
                        : 'Could not load live data',
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _marketStatusMessage!,
                    style: const TextStyle(color: _ink, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hero() => SizedBox(
    height: 330,
    child: Stack(
      fit: StackFit.expand,
      children: [
        const SoftEdgeImage(
          asset: 'assets/images/Marketbg1.png',
          fit: BoxFit.cover,
          alignment: Alignment.center,
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomLeft,
              colors: [Color(0x20FFFFFF), Color(0x00FFFFFF), Color(0x20FFF9EF)],
              stops: [0, .55, 1],
            ),
          ),
        ),
        Positioned(
          left: 18,
          top: 12,
          child: _circleIcon(Icons.arrow_back_rounded, () {
            Navigator.of(context).maybePop();
          }),
        ),
        Positioned(
          right: 17,
          top: 18,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .92),
              borderRadius: BorderRadius.circular(17),
              boxShadow: const [
                BoxShadow(color: Color(0x18000000), blurRadius: 12),
              ],
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.circle, color: Color(0xFF0A9B69), size: 12),
                SizedBox(width: 8),
                Text(
                  'Live Market Data',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Positioned(
          left: 24,
          top: 93,
          right: 95,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Compare Markets',
                style: TextStyle(
                  color: _forest,
                  fontFamily: 'serif',
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _cropSelector() {
    final crops = ['Onion', 'Tomato', 'Potato', 'Cabbage', 'Green Chilli'];
    return SizedBox(
      height: 108,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: crops.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final crop = cropByName(crops[i]);
          final selected = crop.name == _crop;
          return InkWell(
            onTap: () => setState(() => _crop = crop.name),
            borderRadius: BorderRadius.circular(16),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 92,
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 7),
              decoration: BoxDecoration(
                color: selected ? const Color(0xFFF1F8EE) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected ? _forest : const Color(0xFFEDE5D9),
                  width: selected ? 1.7 : 1,
                ),
              ),
              child: Stack(
                children: [
                  Column(
                    children: [
                      Expanded(child: Image.asset(crop.asset)),
                      Text(
                        crop.name,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: selected ? _forest : _ink,
                          fontWeight: selected
                              ? FontWeight.w800
                              : FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  if (selected)
                    const Positioned(
                      top: 0,
                      right: 0,
                      child: Icon(
                        Icons.check_circle_rounded,
                        color: _forest,
                        size: 18,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _quantityControl() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          const Expanded(
            child: Text(
              'Quantity (Quintals)',
              style: TextStyle(
                color: _ink,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF4EDE1),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              '${_quantity.round()} Q',
              style: const TextStyle(
                color: _ink,
                fontSize: 21,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      Row(
        children: [
          IconButton.filledTonal(
            tooltip: 'Decrease quantity',
            onPressed: () => setState(
              () => _quantity = (_quantity - 5).clamp(5, 500).toDouble(),
            ),
            icon: const Icon(Icons.remove_rounded),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: _ink,
            ),
          ),
          Expanded(
            child: Slider(
              value: _quantity,
              min: 5,
              max: 500,
              divisions: 99,
              activeColor: const Color(0xFFFFB65C),
              inactiveColor: const Color(0xFFEADCC8),
              thumbColor: _forest,
              onChanged: (value) => setState(() => _quantity = value),
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'Increase quantity',
            onPressed: () => setState(
              () => _quantity = (_quantity + 5).clamp(5, 500).toDouble(),
            ),
            icon: const Icon(Icons.add_rounded),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: _ink,
            ),
          ),
        ],
      ),
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 15),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('5 Q', style: TextStyle(color: _muted, fontSize: 14)),
            Text('500 Q', style: TextStyle(color: _muted, fontSize: 14)),
          ],
        ),
      ),
    ],
  );

  Widget _locationInputs() => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      onTap: _loadingLocation ? null : _chooseFarmLocation,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: 82,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFEDE5D9)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14),
              child: Icon(
                Icons.location_on_rounded,
                color: Color(0xFFFF6827),
                size: 30,
              ),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Farm Location',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _loadingLocation
                        ? 'Detecting current location...'
                        : _farmLocation == null
                        ? _locationError ?? 'Location unavailable'
                        : '${_farmLocation!.latitude.toStringAsFixed(4)}, ${_farmLocation!.longitude.toStringAsFixed(4)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            if (_loadingLocation)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else ...[
              SizedBox(
                width: 78,
                height: double.infinity,
                child: Image.asset(
                  'assets/images/CompareMarkets.png',
                  fit: BoxFit.cover,
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Icon(Icons.chevron_right_rounded, color: _ink, size: 25),
              ),
            ],
          ],
        ),
      ),
    ),
  );
  Widget _vehicles() => Row(
    children:
        const [
              _Vehicle(name: 'Tractor', asset: 'EMOJIS/Tractor.png'),
              _Vehicle(name: 'Pickup', asset: 'EMOJIS/Pickup.png'),
              _Vehicle(name: 'Tempo', asset: 'EMOJIS/Tempo.png'),
              _Vehicle(name: 'Truck', asset: 'EMOJIS/Truck.png'),
            ]
            .map(
              (item) => Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: item.name == 'Truck' ? 0 : 8),
                  child: item.build(
                    selected: _vehicle == item.name,
                    onTap: () => setState(() => _vehicle = item.name),
                  ),
                ),
              ),
            )
            .toList(),
  );
  Widget _choice(String value, IconData icon) {
    final selected = _ownership == value;
    return InkWell(
      onTap: () => setState(() => _ownership = value),
      borderRadius: BorderRadius.circular(28),
      child: Container(
        height: 59,
        decoration: BoxDecoration(
          color: selected ? _forest : Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: selected ? _forest : const Color(0xFFECE4D7),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: selected ? Colors.white : _ink),
            const SizedBox(width: 10),
            Text(
              value,
              style: TextStyle(
                color: selected ? Colors.white : _ink,
                fontSize: 19,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _vehicleCostInputs() => AnimatedSwitcher(
    duration: const Duration(milliseconds: 220),
    child: _ownership == 'Own'
        ? Column(
            key: const ValueKey('own'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _numberField(
                controller: _mileageController,
                label: 'Mileage (km/L)',
                icon: Icons.local_gas_station_rounded,
                hint: 'Enter your vehicle mileage',
              ),
              if (_vehicle != 'Tractor') ...[
                const SizedBox(height: 13),
                const Text(
                  'Fuel Type',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: ['diesel', 'cng']
                      .map(
                        (fuel) => Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: fuel == 'diesel' ? 10 : 0,
                            ),
                            child: _fuelChoice(fuel),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ],
          )
        : Column(
            key: const ValueKey('rented'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _numberField(
                controller: _rentController,
                label: 'Rent per km (₹)',
                icon: Icons.currency_rupee_rounded,
                hint: 'Enter the rental rate',
              ),
              const SizedBox(height: 7),
              const Text(
                'Rented vehicles use the per-kilometre rate from ProfitLoss.',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
            ],
          ),
  );
  Widget _numberField({
    required TextEditingController controller,
    required String label,
    IconData? icon,
    String? hint,
  }) => TextField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    style: const TextStyle(
      color: _ink,
      fontSize: 17,
      fontWeight: FontWeight.w600,
    ),
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon == null
          ? null
          : Icon(icon, color: const Color(0xFFFF6827)),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: const BorderSide(color: Color(0xFFEDE5D9)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: const BorderSide(color: Color(0xFFEDE5D9)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: const BorderSide(color: _forest, width: 1.5),
      ),
    ),
  );
  Widget _fuelChoice(String fuel) {
    final selected = _fuelType == fuel;
    return InkWell(
      onTap: () => setState(() => _fuelType = fuel),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? _forest : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? _forest : const Color(0xFFEDE5D9),
          ),
        ),
        child: Text(
          fuel.toUpperCase(),
          style: TextStyle(
            color: selected ? Colors.white : _ink,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _circleIcon(IconData icon, VoidCallback tap) => Material(
    color: Colors.white.withValues(alpha: .75),
    shape: const CircleBorder(),
    child: IconButton(
      onPressed: tap,
      icon: Icon(icon, color: _ink),
    ),
  );
}

enum _FarmLocationDialogAction { useDeviceLocation }

class _FarmLocationDialog extends StatefulWidget {
  const _FarmLocationDialog({required this.initialLocation});

  final FarmLocation? initialLocation;

  @override
  State<_FarmLocationDialog> createState() => _FarmLocationDialogState();
}

class _FarmLocationDialogState extends State<_FarmLocationDialog> {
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
    title: const Text('Farm Location'),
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
            Navigator.pop(context, _FarmLocationDialogAction.useDeviceLocation),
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
            ),
          );
        },
        child: const Text('Use location'),
      ),
    ],
  );
}

class _Vehicle {
  const _Vehicle({required this.name, required this.asset});

  final String name;
  final String asset;

  Widget build({required bool selected, required VoidCallback onTap}) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 115,
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFF0F5E9) : const Color(0xFFE1EBCD),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? _forest : const Color(0xFFB8C99B),
              width: 1.4,
            ),
          ),
          child: Column(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: ColoredBox(
                    color: Colors.white,
                    child: SizedBox.expand(
                      child: Image.asset(asset, fit: BoxFit.contain),
                    ),
                  ),
                ),
              ),
              Text(
                name,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
}

class _LoadingOverlay extends StatelessWidget {
  const _LoadingOverlay({required this.asset, required this.label});
  final String asset, label;
  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: ColoredBox(
      color: const Color(0xDFFFFFF8),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(asset, width: 115, height: 115),
            const SizedBox(height: 14),
            Text(
              label,
              style: const TextStyle(
                color: _forest,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class MarketResultsScreen extends StatefulWidget {
  const MarketResultsScreen({
    super.key,
    required this.crop,
    required this.quantity,
    required this.result,
    required this.origin,
    required this.vehicle,
  });
  final String crop;
  final double quantity;
  final MarketSearchResult result;
  final FarmLocation origin;
  final Vehicle vehicle;

  @override
  State<MarketResultsScreen> createState() => _MarketResultsScreenState();
}

enum _MarketResultsTab { trend, compare, details }

class _MarketResultsScreenState extends State<MarketResultsScreen> {
  _MarketResultsTab _tab = _MarketResultsTab.trend;
  int _historyDays = 7;
  int _selectedRouteIndex = 0;
  final _routesMapKey = GlobalKey();

  void _openRoute(MarketQuote market) {
    final index = widget.result.markets.indexOf(market);
    if (index < 0) return;
    setState(() => _selectedRouteIndex = index);
    final mapContext = _routesMapKey.currentContext;
    if (mapContext != null) {
      unawaited(
        Scrollable.ensureVisible(
          mapContext,
          alignment: 0.08,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut,
        ),
      );
    }
  }

  String _money(double value) => value >= 100000
      ? '₹${(value / 100000).toStringAsFixed(1)} Lakh'
      : value.abs() >= 1000
      ? '${value < 0 ? '-₹' : '₹'}${(value.abs() / 1000).toStringAsFixed(1)}k'
      : '${value < 0 ? '-₹' : '₹'}${value.abs().round()}';

  @override
  Widget build(BuildContext context) {
    final best = widget.result.markets.first;
    final selectedIndex = _selectedRouteIndex < widget.result.markets.length
        ? _selectedRouteIndex
        : 0;
    final selectedMarket = widget.result.markets[selectedIndex];
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 10, 22, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _top(context),
                      const SizedBox(height: 18),
                      _best(best),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: OutlinedButton.icon(
                          onPressed: () => _openRoute(best),
                          icon: const Icon(Icons.route_rounded),
                          label: const Text('Road routes to best market'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _forest,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _stat(
                              'Expected Net Profit',
                              _money(best.netProfit),
                              Icons.trending_up_rounded,
                              _forest,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _stat(
                              'Avg. Price (per Q)',
                              _money(best.pricePerQuintal),
                              Icons.currency_rupee_rounded,
                              _forest,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 13),
                      Row(
                        children: [
                          Expanded(
                            child: _smallStat(
                              'Distance',
                              '${best.distanceKm.toStringAsFixed(1)} km',
                              Icons.route_rounded,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _smallStat(
                              'Est. Time',
                              best.durationMin == null
                                  ? '—'
                                  : '${best.durationMin!.round()} min',
                              Icons.access_time_filled_rounded,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _smallStat(
                              'Transport',
                              _money(best.transportCost),
                              Icons.local_shipping_rounded,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      _marketRoutes(),
                      const SizedBox(height: 18),
                      _tabSelector(),
                      const SizedBox(height: 14),
                      if (_tab == _MarketResultsTab.trend)
                        _priceTrend(selectedMarket)
                      else if (_tab == _MarketResultsTab.compare)
                        _comparison(best)
                      else
                        _marketDetails(selectedMarket),
                      const SizedBox(height: 22),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabSelector() {
    const tabs = [
      (_MarketResultsTab.trend, 'Price Trend'),
      (_MarketResultsTab.compare, 'Compare'),
      (_MarketResultsTab.details, 'Market Details'),
    ];
    return Container(
      height: 46,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFF3ECE1),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        children: [
          for (final (tab, label) in tabs)
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(23),
                onTap: () => setState(() => _tab = tab),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _tab == tab ? _forest : Colors.transparent,
                    borderRadius: BorderRadius.circular(23),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: TextStyle(
                        color: _tab == tab ? Colors.white : _muted,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _priceTrend(MarketQuote market) {
    final histories = [
      for (var index = 0; index < widget.result.markets.length; index++)
        _PriceTrendSeries(
          market: widget.result.markets[index],
          color: MarketRoutePalette.colorFor(widget.result.markets, index),
          points: _historyFor(widget.result.markets[index].priceHistory),
        ),
    ];
    final observationCount = histories.fold<int>(
      0,
      (count, history) => count + history.points.length,
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [BoxShadow(color: Color(0x0C000000), blurRadius: 12)],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Price Trend',
                  style: TextStyle(
                    color: _ink,
                    fontFamily: 'serif',
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              DropdownButton<int>(
                value: _historyDays,
                underline: const SizedBox.shrink(),
                borderRadius: BorderRadius.circular(14),
                items: const [7, 30, 90]
                    .map(
                      (days) => DropdownMenuItem(
                        value: days,
                        child: Text('$days Days'),
                      ),
                    )
                    .toList(),
                onChanged: (days) {
                  if (days != null) setState(() => _historyDays = days);
                },
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Last $_historyDays days · ${market.name}: ${_money(market.pricePerQuintal)}/Q',
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
          ),
          const SizedBox(height: 8),
          if (histories.any((history) => history.points.isNotEmpty))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  for (final history in histories)
                    if (history.points.isNotEmpty)
                      _priceLegend(history.market.name, history.color),
                ],
              ),
            ),
          SizedBox(
            height: 190,
            child: observationCount == 0
                ? const Center(
                    child: Text(
                      'Price history is unavailable for this market.',
                      style: TextStyle(color: _muted),
                    ),
                  )
                : _PriceTrendChart(series: histories),
          ),
          if (observationCount > 0) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'All live price observations ($observationCount)',
                style: const TextStyle(
                  color: _ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 6),
            _priceObservations(histories, observationCount),
          ],
        ],
      ),
    );
  }

  List<PricePoint> _historyFor(List<PricePoint> points) {
    final cutoff = DateTime.now().subtract(Duration(days: _historyDays));
    return points.where((point) {
      final date = _parseMarketDate(point.label);
      return date != null && !date.isBefore(cutoff);
    }).toList()..sort((a, b) {
      final first = _parseMarketDate(a.label);
      final second = _parseMarketDate(b.label);
      if (first == null || second == null) return 0;
      return first.compareTo(second);
    });
  }

  DateTime? _parseMarketDate(String value) {
    return _parsePriceDate(value);
  }

  Widget _priceLegend(String market, Color color) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 5),
      Text(market, style: const TextStyle(color: _muted, fontSize: 11)),
    ],
  );

  Widget _priceObservations(
    List<_PriceTrendSeries> histories,
    int observationCount,
  ) {
    final rows =
        [
          for (final history in histories)
            for (final point in history.points)
              _PriceObservation(
                market: history.market.name,
                date: point.label,
                price: point.price,
                color: history.color,
                parsedDate: _parseMarketDate(point.label),
              ),
        ]..sort((a, b) {
          final first = a.parsedDate;
          final second = b.parsedDate;
          if (first == null || second == null) return 0;
          return second.compareTo(first);
        });
    return Container(
      height: math.min(observationCount * 38.0, 228),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListView.builder(
        primary: false,
        itemCount: rows.length,
        itemBuilder: (context, index) {
          final row = rows[index];
          return SizedBox(
            height: 38,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: row.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      row.market,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    row.date,
                    style: const TextStyle(color: _muted, fontSize: 11),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${_money(row.price)}/Q',
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _marketRoutes() {
    final routeCount = widget.result.markets
        .where((market) => market.routePath.length >= 2)
        .length;
    return Container(
      key: _routesMapKey,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF0E8DC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Road routes to nearby markets',
            style: TextStyle(
              color: _ink,
              fontFamily: 'serif',
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            routeCount == 0
                ? 'The live API has not returned road geometry for these markets.'
                : '$routeCount of ${widget.result.markets.length} markets have road geometry.',
            style: const TextStyle(color: _muted, fontSize: 12),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 292,
            child: MarketRoutesMapWidget(
              origin: widget.origin,
              markets: widget.result.markets,
              selectedIndex: _selectedRouteIndex,
              onMarketSelected: (index) {
                setState(() => _selectedRouteIndex = index);
              },
            ),
          ),
          const SizedBox(height: 10),
          _selectedMarketSummary(
            widget.result.markets[_selectedRouteIndex <
                    widget.result.markets.length
                ? _selectedRouteIndex
                : 0],
          ),
          for (var index = 0; index < widget.result.markets.length; index++)
            _nearby(
              widget.result.markets[index],
              widget.result.markets.first.netProfit,
              index,
            ),
        ],
      ),
    );
  }

  Widget _selectedMarketSummary(MarketQuote market) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFF2F7F1),
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: const Color(0xFFDCE9DC)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Selected route · ${market.name}',
          style: const TextStyle(
            color: _forest,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            Expanded(
              child: _selectedValue(
                'Distance',
                '${market.distanceKm.toStringAsFixed(1)} km',
              ),
            ),
            Expanded(
              child: _selectedValue(
                'Travel time',
                market.durationMin == null
                    ? '—'
                    : '${market.durationMin!.round()} min',
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            Expanded(
              child: _selectedValue(
                'Transport (ProfitLoss)',
                _money(market.transportCost),
              ),
            ),
            Expanded(
              child: _selectedValue(
                'Expected net profit',
                _money(market.netProfit),
              ),
            ),
          ],
        ),
        if (market.routePath.length < 2)
          const Padding(
            padding: EdgeInsets.only(top: 7),
            child: Text(
              'No road shape was returned for this market.',
              style: TextStyle(color: _muted, fontSize: 11),
            ),
          ),
      ],
    ),
  );

  Widget _selectedValue(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(color: _muted, fontSize: 10)),
      const SizedBox(height: 2),
      Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: _ink,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );

  Widget _nearby(MarketQuote market, double bestProfit, int index) {
    final selected = index == _selectedRouteIndex;
    final color = MarketRoutePalette.colorFor(widget.result.markets, index);
    final diff = market.netProfit - bestProfit;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: EdgeInsets.only(top: index == 0 ? 12 : 0),
            child: Material(
              color: selected ? const Color(0xFFF2F7F1) : Colors.white,
              borderRadius: BorderRadius.circular(19),
              child: InkWell(
                key: ValueKey('market-route-${market.apmcCode ?? market.name}'),
                borderRadius: BorderRadius.circular(19),
                onTap: () => _openRoute(market),
                child: Container(
                  padding: EdgeInsets.fromLTRB(
                    18,
                    index == 0 ? 22 : 16,
                    18,
                    16,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(19),
                    border: Border.all(color: const Color(0xFFF0E8DC)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              market.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _ink,
                                fontFamily: 'serif',
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${market.distanceKm.toStringAsFixed(1)} km  •  ${market.durationMin?.round() ?? '—'} min',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _muted,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 92,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                _money(market.netProfit),
                                maxLines: 1,
                                style: const TextStyle(
                                  color: _ink,
                                  fontFamily: 'serif',
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '${diff >= 0 ? '+' : ''}${_money(diff)}',
                                maxLines: 1,
                                style: TextStyle(
                                  color: diff >= 0 ? _forest : Colors.red,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: () => _openRoute(market),
                        tooltip: 'View road routes',
                        icon: const Icon(Icons.route_rounded),
                        color: _forest,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (index == 0)
            Positioned(left: 14, top: 0, child: _bestProfitBadge()),
        ],
      ),
    );
  }

  Widget _bestProfitBadge() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF35C995), Color(0xFF07836B)],
      ),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: Colors.white.withValues(alpha: .8)),
      boxShadow: const [
        BoxShadow(color: Color(0x9900B985), blurRadius: 14, spreadRadius: 1),
        BoxShadow(
          color: Color(0x33052E24),
          blurRadius: 5,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 14),
        SizedBox(width: 5),
        Text(
          'Best Profit',
          style: TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );

  Widget _comparison(MarketQuote best) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFF0E8DC)),
    ),
    child: Column(
      children: widget.result.markets.take(4).map((market) {
        final isBest = identical(market, best);
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Text(
                  market.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isBest ? _forest : _ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  _money(market.pricePerQuintal),
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  _money(market.netProfit),
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    color: isBest ? _forest : _ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    ),
  );

  Widget _marketDetails(MarketQuote market) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFF0E8DC)),
    ),
    child: Column(
      children: [
        _detailRow('Market', market.name),
        _detailRow('District', market.district.isEmpty ? '—' : market.district),
        _detailRow('Price per quintal', _money(market.pricePerQuintal)),
        _detailRow('Transport estimate', _money(market.transportCost)),
        if (market.transportCostMin != null && market.transportCostMax != null)
          _detailRow(
            'Transport range',
            '${_money(market.transportCostMin!)} – ${_money(market.transportCostMax!)}',
          ),
        _detailRow('Expected net profit', _money(market.netProfit)),
        if (market.netProfitMin != null && market.netProfitMax != null)
          _detailRow(
            'Net profit range',
            '${_money(market.netProfitMin!)} – ${_money(market.netProfitMax!)}',
          ),
        _detailRow(
          'Road distance',
          '${market.distanceKm.toStringAsFixed(1)} km',
        ),
        _detailRow(
          'Estimated travel time',
          market.durationMin == null
              ? '—'
              : '${market.durationMin!.round()} min',
        ),
        _detailRow(
          'Road geometry',
          market.routePath.length >= 2
              ? '${market.routePath.length} road points'
              : 'Not available',
        ),
      ],
    ),
  );

  Widget _detailRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(color: _muted)),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(color: _ink, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );

  Widget _top(BuildContext context) => Row(
    children: [
      IconButton(
        onPressed: () => Navigator.pop(context),
        icon: const Icon(Icons.arrow_back_rounded, color: _ink, size: 31),
      ),
      Image.asset(cropByName(widget.crop).asset, width: 60, height: 60),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.result.markets.first.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _ink,
                fontFamily: 'serif',
                fontSize: 29,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              '${widget.crop}  •  ${widget.quantity.toInt()} Q',
              style: const TextStyle(
                color: _muted,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      const Icon(Icons.favorite_border_rounded, color: _ink, size: 30),
    ],
  );
  Widget _best(MarketQuote market) => Container(
    height: 340,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(25)),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset('assets/images/CompareMarkets.png', fit: BoxFit.cover),
        DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Color(0xC900251B)],
            ),
          ),
        ),
        Positioned(
          left: 20,
          bottom: 20,
          right: 16,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: _forest,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        '♛  Best Market',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      market.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontFamily: 'serif',
                        fontSize: 39,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${market.distanceKm.toStringAsFixed(1)} km  •  ${market.durationMin?.round() ?? '—'} min',
                      style: const TextStyle(color: Colors.white, fontSize: 20),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xF9FFFDF5),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.trending_up_rounded,
                      color: _forest,
                      size: 31,
                    ),
                    Text(
                      _money(market.netProfit),
                      style: const TextStyle(
                        color: _forest,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Text(
                      'net profit',
                      style: TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
  Widget _stat(String label, String value, IconData icon, Color color) =>
      Container(
        height: 112,
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(color: Color(0x0C000000), blurRadius: 12),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: _muted,
                fontFamily: 'serif',
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      maxLines: 1,
                      style: const TextStyle(
                        color: _forest,
                        fontFamily: 'serif',
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                Icon(icon, color: color, size: 23),
              ],
            ),
          ],
        ),
      );
  Widget _smallStat(String label, String value, IconData icon) => Container(
    height: 104,
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(19),
      border: Border.all(color: const Color(0xFFF0E9DE)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          color: icon == Icons.local_shipping_rounded ? Colors.orange : _forest,
          size: 20,
        ),
        const Spacer(),
        Text(
          label,
          style: const TextStyle(
            color: _muted,
            fontFamily: 'serif',
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        SizedBox(
          width: double.infinity,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: const TextStyle(
                color: _ink,
                fontFamily: 'serif',
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _PriceTrendSeries {
  const _PriceTrendSeries({
    required this.market,
    required this.color,
    required this.points,
  });

  final MarketQuote market;
  final Color color;
  final List<PricePoint> points;
}

class _PriceObservation {
  const _PriceObservation({
    required this.market,
    required this.date,
    required this.price,
    required this.color,
    required this.parsedDate,
  });

  final String market;
  final String date;
  final double price;
  final Color color;
  final DateTime? parsedDate;
}

class _PriceTrendChart extends StatelessWidget {
  const _PriceTrendChart({required this.series});

  final List<_PriceTrendSeries> series;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _PriceTrendPainter(series),
      child: const SizedBox.expand(),
    ),
  );
}

class _PriceTrendPainter extends CustomPainter {
  const _PriceTrendPainter(this.series);

  final List<_PriceTrendSeries> series;

  @override
  void paint(Canvas canvas, Size size) {
    final observations = [
      for (final market in series)
        for (final point in market.points)
          if (_parsePriceDate(point.label) != null)
            (date: _parsePriceDate(point.label)!, price: point.price),
    ];
    if (observations.isEmpty || size.width <= 64 || size.height <= 40) return;

    const left = 52.0;
    const right = 8.0;
    const top = 12.0;
    const bottom = 28.0;
    final plot = Rect.fromLTRB(
      left,
      top,
      size.width - right,
      size.height - bottom,
    );
    var minimum = observations.first.price;
    var maximum = minimum;
    var earliest = observations.first.date;
    var latest = earliest;
    for (final observation in observations.skip(1)) {
      minimum = math.min(minimum, observation.price);
      maximum = math.max(maximum, observation.price);
      if (observation.date.isBefore(earliest)) earliest = observation.date;
      if (observation.date.isAfter(latest)) latest = observation.date;
    }
    final pricePadding = maximum == minimum
        ? math.max(maximum.abs() * .08, 1)
        : (maximum - minimum) * .12;
    minimum -= pricePadding;
    maximum += pricePadding;
    final priceRange = math.max(maximum - minimum, 1);
    final dateRange = latest.difference(earliest).inMilliseconds;

    final gridPaint = Paint()
      ..color = const Color(0xFFEDE7DE)
      ..strokeWidth = 1;
    for (var tick = 0; tick < 4; tick++) {
      final y = plot.top + plot.height * tick / 3;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gridPaint);
      final value = maximum - priceRange * tick / 3;
      final text = TextPainter(
        text: TextSpan(
          text: _axisPrice(value),
          style: const TextStyle(color: _muted, fontSize: 9),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: left - 6);
      text.paint(canvas, Offset(left - text.width - 6, y - text.height / 2));
    }

    for (final market in series) {
      final points = [
        for (final point in market.points)
          if (_parsePriceDate(point.label) case final DateTime date)
            (date: date, price: point.price),
      ]..sort((a, b) => a.date.compareTo(b.date));
      if (points.isEmpty) continue;
      final offsets = points
          .map((point) {
            final x = dateRange == 0
                ? plot.center.dx
                : plot.left +
                      plot.width *
                          point.date.difference(earliest).inMilliseconds /
                          dateRange;
            final y =
                plot.bottom -
                (point.price - minimum) / priceRange * plot.height;
            return Offset(x, y);
          })
          .toList(growable: false);
      if (offsets.length > 1) {
        final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
        for (final point in offsets.skip(1)) {
          path.lineTo(point.dx, point.dy);
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = market.color
            ..strokeWidth = 2.2
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
      for (final point in offsets) {
        canvas.drawCircle(
          point,
          4,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.fill,
        );
        canvas.drawCircle(point, 3, Paint()..color = market.color);
      }
    }

    final ticks = dateRange == 0
        ? [(date: earliest, position: plot.center.dx)]
        : [
            (date: earliest, position: plot.left),
            (
              date: earliest.add(Duration(milliseconds: dateRange ~/ 2)),
              position: plot.center.dx,
            ),
            (date: latest, position: plot.right),
          ];
    for (final tick in ticks) {
      final label =
          '${tick.date.day.toString().padLeft(2, '0')}/${tick.date.month.toString().padLeft(2, '0')}';
      final text = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(color: _muted, fontSize: 9),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final x = (tick.position - text.width / 2)
          .clamp(plot.left, plot.right - text.width)
          .toDouble();
      text.paint(canvas, Offset(x, plot.bottom + 5));
    }
  }

  String _axisPrice(double value) => value.abs() >= 1000
      ? '₹${(value / 1000).toStringAsFixed(1)}k'
      : '₹${value.round()}';

  @override
  bool shouldRepaint(covariant _PriceTrendPainter oldDelegate) =>
      !identical(series, oldDelegate.series);
}
