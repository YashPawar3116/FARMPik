import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/crop_catalog.dart';
import '../widgets/page_background.dart';

const _pickerCream = Color(0xFFFDFAF3);
const _pickerForest = Color(0xFF073D31);
const _pickerInk = Color(0xFF202522);
const _pickerMuted = Color(0xFF68716C);

class CropSelectionScreen extends StatefulWidget {
  const CropSelectionScreen({super.key, this.selectedCrop});

  final String? selectedCrop;

  @override
  State<CropSelectionScreen> createState() => _CropSelectionScreenState();
}

class _CropSelectionScreenState extends State<CropSelectionScreen> {
  late String _selectedCrop;
  String _category = 'All';
  String _query = '';

  @override
  void initState() {
    super.initState();
    _selectedCrop = widget.selectedCrop ?? 'Onion';
  }

  List<CropOption> get _visibleCrops => cropCatalog.where((crop) {
    final categoryMatches = _category == 'All' || crop.category == _category;
    final queryMatches = crop.name.toLowerCase().contains(_query.toLowerCase());
    return categoryMatches && queryMatches;
  }).toList();

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: _pickerCream,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
    child: PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              _header(context),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 11, 22, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Choose your crop',
                      style: TextStyle(
                        color: _pickerForest,
                        fontFamily: 'serif',
                        fontSize: 29,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Select a crop to see its market options.',
                      style: TextStyle(color: _pickerMuted, fontSize: 13),
                    ),
                    const SizedBox(height: 17),
                    _searchField(),
                    const SizedBox(height: 15),
                    const Text(
                      'Browse by category',
                      style: TextStyle(
                        color: _pickerInk,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 9),
                    _categoryFilters(),
                    const SizedBox(height: 13),
                    Row(
                      children: [
                        const Text(
                          'Available crops',
                          style: TextStyle(
                            color: _pickerInk,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${_visibleCrops.length} crops',
                          style: const TextStyle(
                            color: _pickerMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _visibleCrops.isEmpty
                    ? const Center(
                        child: Text(
                          'No crops found. Try another search.',
                          style: TextStyle(color: _pickerMuted),
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
                        itemCount: _visibleCrops.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                              childAspectRatio: .93,
                            ),
                        itemBuilder: (context, index) {
                          final crop = _visibleCrops[index];
                          final selected = crop.name == _selectedCrop;
                          return _cropCard(crop, selected);
                        },
                      ),
              ),
              _selectButton(context),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _header(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 4, 22, 0),
    child: Row(
      children: [
        IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded),
          color: _pickerForest,
          tooltip: 'Back',
        ),
        const SizedBox(width: 3),
        const Text(
          'FARMPik',
          style: TextStyle(
            color: _pickerForest,
            fontFamily: 'serif',
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const Spacer(),
        const Icon(Icons.spa_rounded, color: _pickerForest, size: 24),
      ],
    ),
  );

  Widget _searchField() => Container(
    height: 51,
    padding: const EdgeInsets.symmetric(horizontal: 13),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(26),
      border: Border.all(color: const Color(0xFFECE4D8)),
    ),
    child: Row(
      children: [
        const Icon(Icons.search_rounded, color: _pickerMuted, size: 22),
        const SizedBox(width: 9),
        Expanded(
          child: TextField(
            onChanged: (value) => setState(() => _query = value.trim()),
            style: const TextStyle(color: _pickerInk, fontSize: 14),
            decoration: const InputDecoration(
              hintText: 'Search crops...',
              hintStyle: TextStyle(color: _pickerMuted, fontSize: 14),
              border: InputBorder.none,
              isDense: true,
            ),
          ),
        ),
        if (_query.isNotEmpty)
          IconButton(
            onPressed: () => setState(() => _query = ''),
            icon: const Icon(Icons.close_rounded, size: 19),
            color: _pickerMuted,
            tooltip: 'Clear search',
          ),
      ],
    ),
  );

  Widget _categoryFilters() => SizedBox(
    height: 37,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: cropCategories.length,
      separatorBuilder: (_, _) => const SizedBox(width: 7),
      itemBuilder: (context, index) {
        final category = cropCategories[index];
        final selected = category == _category;
        return ChoiceChip(
          label: Text(category),
          selected: selected,
          onSelected: (_) => setState(() => _category = category),
          showCheckmark: false,
          selectedColor: _pickerForest,
          backgroundColor: Colors.white,
          side: BorderSide(
            color: selected ? _pickerForest : const Color(0xFFE8E1D6),
          ),
          labelStyle: TextStyle(
            color: selected ? Colors.white : _pickerForest,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 7),
          visualDensity: VisualDensity.compact,
        );
      },
    ),
  );

  Widget _cropCard(CropOption crop, bool selected) => InkWell(
    onTap: () => setState(() => _selectedCrop = crop.name),
    borderRadius: BorderRadius.circular(18),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 170),
      padding: const EdgeInsets.fromLTRB(7, 7, 7, 8),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFE6F1E8) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected ? _pickerForest : const Color(0xFFEFE8DC),
          width: selected ? 1.7 : 1,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x090E3C2D),
            blurRadius: 9,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        children: [
          Column(
            children: [
              Expanded(child: Image.asset(crop.asset, fit: BoxFit.contain)),
              const SizedBox(height: 4),
              Text(
                crop.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _pickerInk,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
          if (selected)
            const Positioned(
              top: 0,
              right: 0,
              child: Icon(Icons.check_circle, color: _pickerForest, size: 18),
            ),
        ],
      ),
    ),
  );

  Widget _selectButton(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(22, 10, 22, 12),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: Color(0xFFEDE6D9))),
    ),
    child: SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton(
        onPressed: () => Navigator.pop(context, _selectedCrop),
        style: FilledButton.styleFrom(
          backgroundColor: _pickerForest,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
        child: Text(
          'Select $_selectedCrop',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
    ),
  );
}
