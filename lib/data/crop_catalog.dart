class CropOption {
  const CropOption({
    required this.name,
    required this.category,
    required this.asset,
  });

  final String name;
  final String category;
  final String asset;
}

const cropCategories = [
  'All', 'Vegetables', 'Fruits', 'Leafy Greens',
  'Cereals & Millets', 'Pulses & Legumes', 'Oilseeds',
  'Spices & Condiments', 'Flowers', 'Plantation & Cash', 'Processed & Other',
];

const cropCatalog = <CropOption>[
  CropOption(
    name: 'Onion',
    category: 'Vegetables',
    asset: 'EMOJIS/Onion.png',
  ),
  CropOption(
    name: 'Tomato',
    category: 'Vegetables',
    asset: 'EMOJIS/Tomato.png',
  ),
  CropOption(
    name: 'Potato',
    category: 'Vegetables',
    asset: 'EMOJIS/Potato.png',
  ),
  CropOption(
    name: 'Cabbage',
    category: 'Vegetables',
    asset: 'EMOJIS/Cabbage.png',
  ),
  CropOption(
    name: 'Cauliflower',
    category: 'Vegetables',
    asset: 'EMOJIS/Cauliflower.png',
  ),
  CropOption(
    name: 'Sweet Corn',
    category: 'Cereals & Millets',
    asset: 'EMOJIS/Sweet_Corn.png',
  ),
  CropOption(
    name: 'Kidney Beans',
    category: 'Pulses & Legumes',
    asset: 'EMOJIS/Kidney_Beans.png',
  ),
  CropOption(
    name: 'Beetroot',
    category: 'Vegetables',
    asset: 'EMOJIS/Beetroot.png',
  ),
  CropOption(
    name: 'Eggplant',
    category: 'Vegetables',
    asset: 'EMOJIS/Eggplant.png',
  ),
  CropOption(
    name: 'Bitter Gourd',
    category: 'Vegetables',
    asset: 'EMOJIS/Bitter_Gourd.png',
  ),
  CropOption(
    name: 'Broccoli',
    category: 'Vegetables',
    asset: 'EMOJIS/Broccoli.png',
  ),
  CropOption(
    name: 'Capsicum',
    category: 'Vegetables',
    asset: 'EMOJIS/Capsicum.png',
  ),
  CropOption(
    name: 'Carrot',
    category: 'Vegetables',
    asset: 'EMOJIS/Carrot.png',
  ),
  CropOption(
    name: 'Bottle Gourd',
    category: 'Vegetables',
    asset: 'EMOJIS/Bottle_Gourd.png',
  ),
  CropOption(
    name: 'Tomato Vine',
    category: 'Vegetables',
    asset: 'EMOJIS/Tomato_Vine.png',
  ),
  CropOption(
    name: 'Okra',
    category: 'Vegetables',
    asset: 'EMOJIS/Okra.png',
  ),
  CropOption(
    name: 'Green Beans',
    category: 'Vegetables',
    asset: 'EMOJIS/Green_Beans.png',
  ),
  CropOption(
    name: 'Cucumber',
    category: 'Vegetables',
    asset: 'EMOJIS/Cucumber.png',
  ),
  CropOption(
    name: 'Green Chilli',
    category: 'Spices & Condiments',
    asset: 'EMOJIS/Green_Chilli.png',
  ),
  CropOption(
    name: 'Green Peas',
    category: 'Pulses & Legumes',
    asset: 'EMOJIS/Green_Peas.png',
  ),
  CropOption(
    name: 'Drumstick',
    category: 'Vegetables',
    asset: 'EMOJIS/Drumstick.png',
  ),
  CropOption(
    name: 'Pumpkin',
    category: 'Vegetables',
    asset: 'EMOJIS/Pumpkin.png',
  ),
  CropOption(
    name: 'Radish',
    category: 'Vegetables',
    asset: 'EMOJIS/Radish.png',
  ),
  CropOption(
    name: 'Ridge Gourd',
    category: 'Vegetables',
    asset: 'EMOJIS/Ridge_Gourd.png',
  ),
  CropOption(
    name: 'Raw Banana',
    category: 'Processed & Other',
    asset: 'EMOJIS/Raw_Banana.png',
  ),
  CropOption(
    name: 'Sweet Potato',
    category: 'Vegetables',
    asset: 'EMOJIS/Sweet_Potato.png',
  ),
  CropOption(
    name: 'Ivy Gourd',
    category: 'Vegetables',
    asset: 'EMOJIS/Ivy_Gourd.png',
  ),
  CropOption(
    name: 'Yam',
    category: 'Vegetables',
    asset: 'EMOJIS/Yam.png',
  ),
  CropOption(
    name: 'Colocasia',
    category: 'Vegetables',
    asset: 'EMOJIS/Colocasia.png',
  ),
  CropOption(
    name: 'Zucchini',
    category: 'Vegetables',
    asset: 'EMOJIS/Zucchini.png',
  ),
  CropOption(
    name: 'Grapes',
    category: 'Fruits',
    asset: 'EMOJIS/Grapes.png',
  ),
  CropOption(
    name: 'Pomegranate',
    category: 'Fruits',
    asset: 'EMOJIS/Pomegranate.png',
  ),
  CropOption(
    name: 'Amla',
    category: 'Fruits',
    asset: 'EMOJIS/Amla.png',
  ),
  CropOption(
    name: 'Apple',
    category: 'Fruits',
    asset: 'EMOJIS/Apple.png',
  ),
  CropOption(
    name: 'Avocado',
    category: 'Fruits',
    asset: 'EMOJIS/Avocado.png',
  ),
  CropOption(
    name: 'Mango',
    category: 'Fruits',
    asset: 'EMOJIS/Mango.png',
  ),
  CropOption(
    name: 'Sapodilla',
    category: 'Fruits',
    asset: 'EMOJIS/Sapodilla.png',
  ),
  CropOption(
    name: 'Custard Apple',
    category: 'Fruits',
    asset: 'EMOJIS/Custard_Apple.png',
  ),
  CropOption(
    name: 'Sugar Apple',
    category: 'Fruits',
    asset: 'EMOJIS/Sugar_Apple.png',
  ),
  CropOption(
    name: 'Fig',
    category: 'Fruits',
    asset: 'EMOJIS/Fig.png',
  ),
  CropOption(
    name: 'Anjeer',
    category: 'Fruits',
    asset: 'EMOJIS/Anjeer.png',
  ),
  CropOption(
    name: 'Guava',
    category: 'Fruits',
    asset: 'EMOJIS/Guava.png',
  ),
  CropOption(
    name: 'Jackfruit',
    category: 'Fruits',
    asset: 'EMOJIS/Jackfruit.png',
  ),
  CropOption(
    name: 'Raw Mango',
    category: 'Fruits',
    asset: 'EMOJIS/Raw_Mango.png',
  ),
  CropOption(
    name: 'Lemon',
    category: 'Fruits',
    asset: 'EMOJIS/Lemon.png',
  ),
  CropOption(
    name: 'Mango (Alphonso)',
    category: 'Fruits',
    asset: 'EMOJIS/Mango_Alphonso.png',
  ),
  CropOption(
    name: 'Muskmelon',
    category: 'Fruits',
    asset: 'EMOJIS/Muskmelon.png',
  ),
  CropOption(
    name: 'Orange',
    category: 'Fruits',
    asset: 'EMOJIS/Orange.png',
  ),
  CropOption(
    name: 'Papaya',
    category: 'Fruits',
    asset: 'EMOJIS/Papaya.png',
  ),
  CropOption(
    name: 'Pear',
    category: 'Fruits',
    asset: 'EMOJIS/Pear.png',
  ),
  CropOption(
    name: 'Pineapple',
    category: 'Fruits',
    asset: 'EMOJIS/Pineapple.png',
  ),
  CropOption(
    name: 'Plum',
    category: 'Fruits',
    asset: 'EMOJIS/Plum.png',
  ),
  CropOption(
    name: 'Strawberry',
    category: 'Fruits',
    asset: 'EMOJIS/Strawberry.png',
  ),
  CropOption(
    name: 'Sweet Lime',
    category: 'Fruits',
    asset: 'EMOJIS/Sweet_Lime.png',
  ),
  CropOption(
    name: 'Watermelon',
    category: 'Fruits',
    asset: 'EMOJIS/Watermelon.png',
  ),
  CropOption(
    name: 'Amaranth Greens',
    category: 'Leafy Greens',
    asset: 'EMOJIS/Amaranth_Greens.png',
  ),
  CropOption(
    name: 'Red Spinach',
    category: 'Leafy Greens',
    asset: 'EMOJIS/Red_Spinach.png',
  ),
  CropOption(
    name: 'Coriander Leaves',
    category: 'Leafy Greens',
    asset: 'EMOJIS/Coriander_Leaves.png',
  ),
  CropOption(
    name: 'Fenugreek Greens',
    category: 'Leafy Greens',
    asset: 'EMOJIS/Fenugreek_Greens.png',
  ),
  CropOption(
    name: 'Curry Leaves',
    category: 'Leafy Greens',
    asset: 'EMOJIS/Curry_Leaves.png',
  ),
  CropOption(
    name: 'Dill',
    category: 'Leafy Greens',
    asset: 'EMOJIS/Dill.png',
  ),
  CropOption(
    name: 'Mustard Greens',
    category: 'Leafy Greens',
    asset: 'EMOJIS/Mustard_Greens.png',
  ),
  CropOption(
    name: 'Cabbage Greens',
    category: 'Leafy Greens',
    asset: 'EMOJIS/Cabbage_Greens.png',
  ),
  CropOption(
    name: 'Mint',
    category: 'Leafy Greens',
    asset: 'EMOJIS/Mint.png',
  ),
  CropOption(
    name: 'Spring Onion',
    category: 'Leafy Greens',
    asset: 'EMOJIS/Spring_Onion.png',
  ),
  CropOption(
    name: 'Spinach',
    category: 'Leafy Greens',
    asset: 'EMOJIS/Spinach.png',
  ),
  CropOption(
    name: 'Lettuce',
    category: 'Leafy Greens',
    asset: 'EMOJIS/Lettuce.png',
  ),
  CropOption(
    name: 'Red Amaranth',
    category: 'Leafy Greens',
    asset: 'EMOJIS/Red_Amaranth.png',
  ),
  CropOption(
    name: 'Spinach Bunch',
    category: 'Leafy Greens',
    asset: 'EMOJIS/Spinach_Bunch.png',
  ),
  CropOption(
    name: 'Rice',
    category: 'Cereals & Millets',
    asset: 'EMOJIS/Rice.png',
  ),
  CropOption(
    name: 'Wheat',
    category: 'Cereals & Millets',
    asset: 'EMOJIS/Wheat.png',
  ),
  CropOption(
    name: 'Maize',
    category: 'Cereals & Millets',
    asset: 'EMOJIS/Maize.png',
  ),
  CropOption(
    name: 'Pearl Millet',
    category: 'Cereals & Millets',
    asset: 'EMOJIS/Pearl_Millet.png',
  ),
  CropOption(
    name: 'Sorghum',
    category: 'Cereals & Millets',
    asset: 'EMOJIS/Sorghum.png',
  ),
  CropOption(
    name: 'Finger Millet',
    category: 'Cereals & Millets',
    asset: 'EMOJIS/Finger_Millet.png',
  ),
  CropOption(
    name: 'Paddy',
    category: 'Cereals & Millets',
    asset: 'EMOJIS/Paddy.png',
  ),
  CropOption(
    name: 'Ragi',
    category: 'Cereals & Millets',
    asset: 'EMOJIS/Ragi.png',
  ),
  CropOption(
    name: 'Soybean',
    category: 'Pulses & Legumes',
    asset: 'EMOJIS/Soybean.png',
  ),
  CropOption(
    name: 'Chickpea',
    category: 'Pulses & Legumes',
    asset: 'EMOJIS/Chickpea.png',
  ),
  CropOption(
    name: 'Black Gram',
    category: 'Pulses & Legumes',
    asset: 'EMOJIS/Black_Gram.png',
  ),
  CropOption(
    name: 'White Beans',
    category: 'Pulses & Legumes',
    asset: 'EMOJIS/White_Beans.png',
  ),
  CropOption(
    name: 'Chana Dal',
    category: 'Pulses & Legumes',
    asset: 'EMOJIS/Chana_Dal.png',
  ),
  CropOption(
    name: 'Horse Gram',
    category: 'Pulses & Legumes',
    asset: 'EMOJIS/Horse_Gram.png',
  ),
  CropOption(
    name: 'Red Lentils',
    category: 'Pulses & Legumes',
    asset: 'EMOJIS/Red_Lentils.png',
  ),
  CropOption(
    name: 'Masoor Dal',
    category: 'Pulses & Legumes',
    asset: 'EMOJIS/Masoor_Dal.png',
  ),
  CropOption(
    name: 'Dry Peas',
    category: 'Pulses & Legumes',
    asset: 'EMOJIS/Dry_Peas.png',
  ),
  CropOption(
    name: 'Cowpea',
    category: 'Pulses & Legumes',
    asset: 'EMOJIS/Cowpea.png',
  ),
  CropOption(
    name: 'Tur Dal',
    category: 'Pulses & Legumes',
    asset: 'EMOJIS/Tur_Dal.png',
  ),
  CropOption(
    name: 'Green Chilli',
    category: 'Spices & Condiments',
    asset: 'EMOJIS/Green_Chilli_2.png',
  ),
  CropOption(
    name: 'Red Chilli',
    category: 'Spices & Condiments',
    asset: 'EMOJIS/Red_Chilli.png',
  ),
  CropOption(
    name: 'Turmeric',
    category: 'Spices & Condiments',
    asset: 'EMOJIS/Turmeric.png',
  ),
  CropOption(
    name: 'Ginger',
    category: 'Spices & Condiments',
    asset: 'EMOJIS/Ginger.png',
  ),
  CropOption(
    name: 'Black Pepper',
    category: 'Spices & Condiments',
    asset: 'EMOJIS/Black_Pepper.png',
  ),
  CropOption(
    name: 'Cardamom',
    category: 'Spices & Condiments',
    asset: 'EMOJIS/Cardamom.png',
  ),
  CropOption(
    name: 'Coriander Seed',
    category: 'Spices & Condiments',
    asset: 'EMOJIS/Coriander_Seed.png',
  ),
  CropOption(
    name: 'Cinnamon',
    category: 'Spices & Condiments',
    asset: 'EMOJIS/Cinnamon.png',
  ),
  CropOption(
    name: 'Mustard Seed',
    category: 'Oilseeds',
    asset: 'EMOJIS/Mustard_Seed.png',
  ),
  CropOption(
    name: 'Cumin',
    category: 'Spices & Condiments',
    asset: 'EMOJIS/Cumin.png',
  ),
  CropOption(
    name: 'Garlic Flakes',
    category: 'Spices & Condiments',
    asset: 'EMOJIS/Garlic_Flakes.png',
  ),
  CropOption(
    name: 'Garlic',
    category: 'Spices & Condiments',
    asset: 'EMOJIS/Garlic.png',
  ),
  CropOption(
    name: 'Fennel',
    category: 'Spices & Condiments',
    asset: 'EMOJIS/Fennel.png',
  ),
  CropOption(
    name: 'Aster',
    category: 'Flowers',
    asset: 'EMOJIS/Aster.png',
  ),
  CropOption(
    name: 'Carnation',
    category: 'Flowers',
    asset: 'EMOJIS/Carnation.png',
  ),
  CropOption(
    name: 'Chrysanthemum',
    category: 'Flowers',
    asset: 'EMOJIS/Chrysanthemum.png',
  ),
  CropOption(
    name: 'Gladiolus',
    category: 'Flowers',
    asset: 'EMOJIS/Gladiolus.png',
  ),
  CropOption(
    name: 'Jasmine',
    category: 'Flowers',
    asset: 'EMOJIS/Jasmine.png',
  ),
  CropOption(
    name: 'Marigold',
    category: 'Flowers',
    asset: 'EMOJIS/Marigold.png',
  ),
  CropOption(
    name: 'Rose',
    category: 'Flowers',
    asset: 'EMOJIS/Rose.png',
  ),
  CropOption(name: 'Almond', category: 'Plantation & Cash', asset: 'EMOJIS/Almond.png'),
  CropOption(name: 'Cashew', category: 'Plantation & Cash', asset: 'EMOJIS/Cashew.png'),
  CropOption(
    name: 'Betel Nut',
    category: 'Plantation & Cash',
    asset: 'EMOJIS/Betel_Nut.png',
  ),
  CropOption(name: 'Coconut', category: 'Plantation & Cash', asset: 'EMOJIS/Coconut.png'),
  CropOption(
    name: 'Cotton',
    category: 'Plantation & Cash',
    asset: 'EMOJIS/Cotton.png',
  ),
  CropOption(
    name: 'Sugarcane',
    category: 'Plantation & Cash',
    asset: 'EMOJIS/Sugarcane.png',
  ),
  CropOption(
    name: 'Green Gram',
    category: 'Pulses & Legumes',
    asset: 'EMOJIS/Green_Gram.png',
  ),
  CropOption(name: 'Lentil', category: 'Pulses & Legumes', asset: 'EMOJIS/Lentil.png'),
  CropOption(
    name: 'Peas (Dry)',
    category: 'Pulses & Legumes',
    asset: 'EMOJIS/Peas_Dry.png',
  ),
];

CropOption cropByName(String name) => cropCatalog.firstWhere(
  (crop) => crop.name == name,
  orElse: () => cropCatalog.first,
);
