// lib/screens/offline_ai_screen.dart

import 'package:flutter/material.dart';

class OfflineAIScreen extends StatefulWidget {
  const OfflineAIScreen({super.key});

  @override
  State<OfflineAIScreen> createState() => _OfflineAIScreenState();
}

class _OfflineAIScreenState extends State<OfflineAIScreen> {
  final List<FaqItem> _faqs = [
    FaqItem(
      question: '🌱 How to improve soil fertility?',
      answer:
          'Natural Methods:\n\n1. Add organic compost - Kitchen scraps, leaves, grass clippings\n2. Use cover crops - Clover, beans, peas to fix nitrogen\n3. Practice crop rotation - Change crops each season\n4. Add natural fertilizers - Cow/chicken manure, bone meal\n5. Use mulch - Straw, wood chips to retain moisture',
      category: 'Soil & Fertilizer',
    ),
    FaqItem(
      question: '🍅 Best vegetables for beginners?',
      answer:
          'Easy to Grow Vegetables:\n\n1. Tomatoes - Grow quickly, high yield\n2. Lettuce - Fast-growing, can harvest multiple times\n3. Radishes - Ready in 25-30 days\n4. Green beans - Climbing or bush varieties\n5. Peppers - Both sweet and hot varieties\n6. Zucchini - Very productive\n7. Cucumbers - Great for salads',
      category: 'Crops',
    ),
    FaqItem(
      question: '💧 How often to water plants?',
      answer:
          'Watering Guidelines:\n\n• Hot weather: Daily early morning\n• Cool weather: Every 2-3 days\n• Check soil: Insert finger 1-2 inches deep\n• Best time: Early morning (5-9 AM)\n• Avoid: Watering leaves to prevent fungus\n\nSigns of overwatering: Yellow leaves, wilting despite wet soil\nSigns of underwatering: Dry, crispy leaves, soil pulling away from pot',
      category: 'Irrigation',
    ),
    FaqItem(
      question: '🐛 Natural pest control methods?',
      answer:
          'Organic Pest Control:\n\n• Neem oil spray - Mix 2 tsp neem oil + 1 tsp soap in 1 liter water\n• Companion planting - Marigolds repel insects\n• Beneficial insects - Ladybugs eat aphids\n• Garlic/chili spray - Blend garlic/chili with water\n• Diatomaceous earth - For crawling insects\n• Beer traps - For slugs and snails\n• Hand picking - Remove pests manually',
      category: 'Pest Control',
    ),
    FaqItem(
      question: '📅 When to harvest crops?',
      answer:
          'Harvesting Guide:\n\n• Tomatoes: Firm, full color, slightly soft\n• Lettuce: Before bolting (flowering)\n• Carrots: 60-80 days, check size\n• Potatoes: When foliage yellows and dies back\n• Corn: When silks turn brown\n• Peas: When pods are plump but before they harden\n• Cucumbers: 50-70 days, before yellowing',
      category: 'Harvesting',
    ),
    FaqItem(
      question: '💰 How to increase farm profit?',
      answer:
          'Profit Maximization Tips:\n\n1. Diversify crops - Grow multiple types\n2. Direct marketing - Farmers markets, online sales\n3. Value addition - Process raw products (jams, pickles)\n4. Reduce waste - Compost, animal feed\n5. Efficient irrigation - Drip systems save water\n6. Bulk buying - Inputs in bulk for discounts\n7. Record keeping - Track expenses and income',
      category: 'Business',
    ),
    FaqItem(
      question: '🌿 Starting organic farming?',
      answer:
          'Organic Farming Steps:\n\n1. Soil preparation - Test soil, add organic matter\n2. Certification - Research local organic standards\n3. Seed selection - Use organic, non-GMO seeds\n4. Natural pest control - Avoid synthetic pesticides\n5. Compost system - Create your own compost\n6. Crop rotation - Prevent soil depletion\n7. Water management - Rainwater harvesting',
      category: 'Organic Farming',
    ),
    FaqItem(
      question: '☀️ Best crops for hot climate?',
      answer:
          'Heat-Tolerant Crops:\n\n• Okra - Thrives in heat\n• Sweet potatoes - Love warm soil\n• Eggplant - Heat-loving vegetable\n• Peppers - Both sweet and hot varieties\n• Melons - Watermelon, cantaloupe\n• Cowpeas - Traditional tropical crop\n• Cassava - Very drought tolerant',
      category: 'Climate',
    ),
    FaqItem(
      question: '🌧️ Protecting crops from heavy rain?',
      answer:
          'Rain Protection Measures:\n\n• Raised beds - Improve drainage\n• Cover crops - Prevent soil erosion\n• Greenhouses/tunnels - Controlled environment\n• Proper spacing - Allow air circulation\n• Drainage ditches - Channel excess water\n• Mulching - Protect soil surface\n• Staking - Support plants against wind',
      category: 'Weather',
    ),
    FaqItem(
      question: '🚜 Small farm equipment needed?',
      answer:
          'Essential Farm Tools:\n\nBasic Tools:\n• Spade, hoe, rake\n• Watering can/hose\n• Pruning shears\n• Wheelbarrow\n\nSmall Equipment:\n• Hand tiller/cultivator\n• Sprayer for pesticides\n• Seed spreader\n• Soil testing kit\n\nOptional for larger plots:\n• Small tractor\n• Irrigation system\n• Greenhouse',
      category: 'Equipment',
    ),
  ];

  String _selectedCategory = 'All';
  final List<String> _categories = [
    'All',
    'Soil & Fertilizer',
    'Crops',
    'Irrigation',
    'Pest Control',
    'Harvesting',
    'Business',
    'Organic Farming',
    'Climate',
    'Weather',
    'Equipment',
  ];

  List<FaqItem> get _filteredFaqs {
    if (_selectedCategory == 'All') {
      return _faqs;
    }
    return _faqs.where((faq) => faq.category == _selectedCategory).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Agricultural FAQs'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          // Search and Filter
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.green[50],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Need help with farming?',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Browse common agricultural questions and answers',
                  style: TextStyle(fontSize: 14, color: Colors.grey),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 50,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    itemBuilder: (context, index) {
                      final category = _categories[index];
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(category),
                          selected: _selectedCategory == category,
                          onSelected: (selected) {
                            setState(() {
                              _selectedCategory = selected ? category : 'All';
                            });
                          },
                          backgroundColor: Colors.grey[200],
                          selectedColor: Colors.green,
                          labelStyle: TextStyle(
                            color: _selectedCategory == category
                                ? Colors.white
                                : Colors.black,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          // FAQ List
          Expanded(
            child: _filteredFaqs.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No FAQs found for this category',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _filteredFaqs.length,
                    itemBuilder: (context, index) {
                      final faq = _filteredFaqs[index];
                      return FaqCard(faq: faq);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class FaqItem {
  final String question;
  final String answer;
  final String category;

  FaqItem({
    required this.question,
    required this.answer,
    required this.category,
  });
}

class FaqCard extends StatefulWidget {
  final FaqItem faq;

  const FaqCard({super.key, required this.faq});

  @override
  State<FaqCard> createState() => _FaqCardState();
}

class _FaqCardState extends State<FaqCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          ListTile(
            title: Text(
              widget.faq.question,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
            trailing: Icon(
              _isExpanded ? Icons.expand_less : Icons.expand_more,
              color: Colors.green,
            ),
            onTap: () {
              setState(() {
                _isExpanded = !_isExpanded;
              });
            },
          ),
          if (_isExpanded)
            Container(
              padding: const EdgeInsets.all(16),
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Category badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green[100],
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      widget.faq.category,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.green[800],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.faq.answer,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.6,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
