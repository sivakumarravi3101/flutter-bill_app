import 'package:flutter/material.dart';

class QuantityCounter extends StatefulWidget {
  final ValueChanged<double> onQuantityChanged;
  final double initialValue;

  const QuantityCounter({
    super.key,
    required this.onQuantityChanged,
    this.initialValue = 1.0,
  });

  @override
  State<QuantityCounter> createState() => _QuantityCounterState();
}

class _QuantityCounterState extends State<QuantityCounter> {
  late TextEditingController quantityCount;
  final double step = 1.0;

  @override
  @override
  void initState() {
    super.initState();
    quantityCount = TextEditingController(
      text: widget.initialValue.toStringAsFixed(2),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onQuantityChanged(_currentValue);
    });
  }

  @override
  void dispose() {
    quantityCount.dispose();
    super.dispose();
  }

  double get _currentValue => double.tryParse(quantityCount.text) ?? 0.0;

  void _updateValue(double value) {
    setState(() {
      quantityCount.text = value.toStringAsFixed(2);
    });
    widget.onQuantityChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: () {
            double newVal = (_currentValue - step).clamp(0.0, double.infinity);
            _updateValue(newVal);
          },
          icon: Icon(Icons.remove),
        ),
        SizedBox(
          width: 48.8,
          height: 60,
          child: TextFormField(
            controller: quantityCount,
            keyboardType: TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (value) {
              double val = double.tryParse(value) ?? 0.0;
              widget.onQuantityChanged(val);
              setState(() {});
            },
          ),
        ),
        IconButton(
          onPressed: () {
            double newVal = _currentValue + step;
            _updateValue(newVal);
          },
          icon: Icon(Icons.add),
        ),
      ],
    );
  }
}
