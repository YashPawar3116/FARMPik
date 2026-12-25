import 'package:flutter/material.dart';

import 'service_workspace.dart';
import '../utils/language.dart';
import 'transport_screen.dart';

const _forest = Color(0xFF075A43);
const _leafy = Color(0xFF438B3D);
const _ink = Color(0xFF202522);
const _muted = Color(0xFF3F5B49);

class SupplyChainScreen extends StatelessWidget {
  const SupplyChainScreen({super.key});

  static const _features = [
    _SupplyFeature(
      title: 'Create Lot',
      image: 'assets/supply/ListProduce.png',
      color: Color(0xFFDDF2D3),
      description:
          'Prepare a produce listing with its crop, quantity, grade, and '
          'availability so it is ready to share with buyers.',
    ),
    _SupplyFeature(
      title: 'Farmer Groups',
      image: 'assets/supply/FarmGroups.png',
      color: Color(0xFFFFEDB8),
      description:
          'Learn about farmer groups and how growers can coordinate '
          'produce, transport, and market access.',
    ),
    _SupplyFeature(
      title: 'About Schemes',
      image: 'assets/supply/Schemes.png',
      color: Color(0xFFFFDFC0),
      description:
          'Explore agricultural schemes, their intended benefits, and the '
          'documents farmers may need when checking eligibility.',
    ),
    _SupplyFeature(
      title: 'Transport planning',
      image: 'assets/supply/Transport.png',
      color: Color(0xFFE9DDF7),
      description:
          'Planning preview only. Review the details needed to arrange produce transport, including '
          'pickup location, destination, load, and preferred date.',
    ),
    _SupplyFeature(
      title: 'Find Buyers',
      image: 'assets/supply/FindBuyers.png',
      color: Color(0xFFE9DDF7),
      description:
          'Browse buyer requirements and create a crop-specific request for '
          'farmers to respond to.',
    ),
    _SupplyFeature(
      title: 'Offers & Orders',
      image: 'assets/supply/TrackOrders.png',
      color: Color(0xFFDDF2D3),
      description:
          'Keep key order details together, from confirmation and dispatch '
          'through delivery.',
    ),
    _SupplyFeature(
      title: 'Payment guidance',
      image: 'assets/supply/PaymentsSettlement.png',
      color: Color(0xFFFFEDB8),
      description:
          'Information only; FARMPik does not transfer money. Review information used to reconcile a produce sale, such as '
          'the agreed amount, deductions, and payment status.',
    ),
    _SupplyFeature(
      title: 'FPO Services',
      image: 'assets/supply/FPO.png',
      color: Color(0xFFFFDFC0),
      description:
          'Find out how Farmer Producer Organisations can support growers '
          'with aggregation, market access, and shared services.',
    ),
  ];

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(21, 16, 21, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('Supply Chain','पुरवठा साखळी'),
              style: TextStyle(
                color: _forest,
                fontFamily: 'serif',
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              tr('Tools for your produce journey','शेतमाल विक्रीसाठी आवश्यक सेवा'),
              style: TextStyle(color: _muted, fontSize: 13),
            ),
          ],
        ),
      ),
      Expanded(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
              child: Material(
                color: _forest,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  key: const ValueKey('supply-profile-button'),
                  onTap: () => openWorkspace(context, 'profile'),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFE0C77F),
                        width: 1.2,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x180E3C2D),
                          blurRadius: 8,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 21,
                          backgroundColor: Color(0x33FFFFFF),
                          child: Icon(
                            Icons.person_outline_rounded,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tr('Profile','प्रोफाइल'),
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                tr('Sign in or complete your profile','लॉग इन करा किंवा प्रोफाइल पूर्ण करा'),
                                style: TextStyle(
                                  color: Color(0xFFF9F2DF),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: Colors.white,
                          size: 17,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 95),
                itemCount: _features.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.16,
                ),
                itemBuilder: (context, index) {
                  final feature = _features[index];
                  return _SupplyFeatureCard(
                    feature: feature,
                    onTap: () {
                      switch (feature.title) {
                        case 'Create Lot': openWorkspace(context, 'newlot'); break;
                        case 'Transport planning':
                          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const TransportScreen()));
                          break;
                        case 'Find Buyers': openWorkspace(context, 'marketplace', tab: 'demands'); break;
                        case 'About Schemes': openWorkspace(context, 'schemes'); break;
                        case 'Offers & Orders': openWorkspace(context, 'offers'); break;
                        case 'FPO Services': openWorkspace(context, 'profile'); break;
                        default: _showFeatureDetails(context, feature);
                      }
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ],
  );

  void _showFeatureDetails(BuildContext context, _SupplyFeature feature) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: const Color(0xFFFFFDF7),
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 100,
                  height: 94,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: feature.color,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Image.asset(feature.image, fit: BoxFit.contain),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                tr(feature.title, const {
                  'Create Lot':'लॉट तयार करा','Farmer Groups':'शेतकरी गट','About Schemes':'योजना',
                  'Transport planning':'वाहतूक नियोजन','Find Buyers':'खरेदीदार शोधा','Offers & Orders':'ऑफर व ऑर्डर',
                  'Payment guidance':'पेमेंट मार्गदर्शन','FPO Services':'FPO सेवा',
                }[feature.title] ?? feature.title),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _forest,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                feature.description,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _ink, fontSize: 14, height: 1.45),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                style: FilledButton.styleFrom(
                  backgroundColor: _forest,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SupplyFeature {
  const _SupplyFeature({
    required this.title,
    required this.image,
    required this.color,
    required this.description,
  });

  final String title;
  final String image;
  final Color color;
  final String description;
}

class _SupplyFeatureCard extends StatelessWidget {
  const _SupplyFeatureCard({required this.feature, required this.onTap});

  final _SupplyFeature feature;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: _leafy,
    borderRadius: BorderRadius.circular(20),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF7AB968), width: 1.2),
        ),
        child: Column(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: ColoredBox(
                  color: Colors.white,
                  child: SizedBox.expand(
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Transform.scale(
                        alignment: Alignment.topCenter,
                        scale:
                            feature.title == 'Offers & Orders' ||
                                feature.title == 'Payment guidance'
                            ? 1.14
                            : 1,
                        child: Image.asset(feature.image, fit: BoxFit.contain),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 7),
            Text(
              tr(feature.title, const {
                  'Create Lot':'लॉट तयार करा','Farmer Groups':'शेतकरी गट','About Schemes':'योजना',
                  'Transport planning':'वाहतूक नियोजन','Find Buyers':'खरेदीदार शोधा','Offers & Orders':'ऑफर व ऑर्डर',
                  'Payment guidance':'पेमेंट मार्गदर्शन','FPO Services':'FPO सेवा',
                }[feature.title] ?? feature.title),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                height: 1.05,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
