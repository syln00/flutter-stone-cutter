import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/calculator_provider.dart';
import '../models/product.dart';
import '../widgets/cut_visualizer.dart'; // Correctly import the visualizer

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  // Controllers for the main slab input
  final _slabWidthController = TextEditingController();
  final _slabHeightController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Initialize controllers with values from the provider
    final provider = context.read<CalculatorProvider>();
    _slabWidthController.text = provider.mainSlab.width.toString();
    _slabHeightController.text = provider.mainSlab.height.toString();
  }

  @override
  void dispose() {
    _slabWidthController.dispose();
    _slabHeightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Use a Consumer to react to changes in the provider
    return Consumer<CalculatorProvider>(
      builder: (context, provider, child) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('石材切割计算器'),
          ),
          body: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildMainSlabInput(provider),
                  const SizedBox(height: 24),
                  _buildProductInputList(provider),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () {
                      FocusManager.instance.primaryFocus?.unfocus();
                      provider.calculate();
                    },
                    icon: const Icon(Icons.calculate_outlined),
                    label: const Text('开始计算'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      textStyle: const TextStyle(fontSize: 18),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Result visualization will be added here
                  if (provider.cutResult != null)
                    CutVisualizer(
                      result: provider.cutResult!,
                      slab: provider.mainSlab,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMainSlabInput(CalculatorProvider provider) {
    return Card(
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('原始板材尺寸 (mm)', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _slabWidthController,
                    decoration: const InputDecoration(
                      labelText: '宽度',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))],
                    onChanged: (value) => provider.updateMainSlab(width: double.tryParse(value)),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _slabHeightController,
                    decoration: const InputDecoration(
                      labelText: '高度',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))],
                    onChanged: (value) => provider.updateMainSlab(height: double.tryParse(value)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductInputList(CalculatorProvider provider) {
    return Card(
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('成品规格列表', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            if (provider.products.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24.0),
                child: Center(child: Text('请添加成品规格')),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: provider.products.length,
                itemBuilder: (context, index) {
                  // Use a unique key for each item to help Flutter manage state correctly
                  return _ProductInputListItem(
                    key: ValueKey(provider.products[index].hashCode + index),
                    product: provider.products[index],
                    onUpdate: (p) => provider.updateProduct(index, width: p.width, height: p.height, quantity: p.quantity),
                    onRemove: () => provider.removeProduct(index),
                  );
                },
              ),
            const SizedBox(height: 16),
            Center(
              child: TextButton.icon(
                onPressed: () => provider.addProduct(),
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('添加新规格'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// A dedicated StatefulWidget to manage its own controllers for better performance
class _ProductInputListItem extends StatefulWidget {
  final Product product;
  final VoidCallback onRemove;
  final ValueChanged<Product> onUpdate;

  const _ProductInputListItem({
    super.key,
    required this.product,
    required this.onRemove,
    required this.onUpdate,
  });

  @override
  State<_ProductInputListItem> createState() => _ProductInputListItemState();
}

class _ProductInputListItemState extends State<_ProductInputListItem> {
  late final TextEditingController _widthController;
  late final TextEditingController _heightController;
  late final TextEditingController _quantityController;

  // Helper function to format numbers, removing trailing ".0"
  String _formatDouble(double value) {
    if (value == 0) return '';
    if (value == value.toInt()) {
      return value.toInt().toString();
    }
    return value.toString();
  }

  @override
  void initState() {
    super.initState();
    // Use the new formatting helper for width and height
    _widthController = TextEditingController(text: _formatDouble(widget.product.width));
    _heightController = TextEditingController(text: _formatDouble(widget.product.height));
    _quantityController = TextEditingController(text: widget.product.quantity.toString());

    // Add listeners to trigger updates only when editing is complete (focus is lost)
    // This is a more robust way to handle updates than onChanged
    _widthController.addListener(_triggerUpdate);
    _heightController.addListener(_triggerUpdate);
    _quantityController.addListener(_triggerUpdate);
  }

  @override
  void dispose() {
    _widthController.removeListener(_triggerUpdate);
    _heightController.removeListener(_triggerUpdate);
    _quantityController.removeListener(_triggerUpdate);
    _widthController.dispose();
    _heightController.dispose();
    _quantityController.dispose();
    super.dispose();
  }
  
  void _triggerUpdate() {
    // The listener will fire on every change, but we only update the provider.
    // The provider should be smart about when it calls notifyListeners().
    // For a smoother experience, the provider should only notify after a batch of updates
    // or on explicit user action, not on every character change.
    widget.onUpdate(
      Product(
        width: double.tryParse(_widthController.text) ?? 0,
        height: double.tryParse(_heightController.text) ?? 0,
        quantity: int.tryParse(_quantityController.text) ?? 1,
      )
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 3,
            child: TextFormField(
              controller: _widthController,
              decoration: const InputDecoration(labelText: '宽'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))],
              onChanged: (value) => _triggerUpdate(),
            ),
          ),
          const SizedBox(width: 8),
          const Text('x'),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: TextFormField(
              controller: _heightController,
              decoration: const InputDecoration(labelText: '高'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}'))], // Fixed typo: RegGexp -> RegExp
              onChanged: (value) => _triggerUpdate(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: TextFormField(
              controller: _quantityController,
              decoration: const InputDecoration(labelText: '数量'),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (value) => _triggerUpdate(),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.remove_circle_outline, color: Colors.redAccent),
            onPressed: widget.onRemove,
          ),
        ],
      ),
    );
  }
}