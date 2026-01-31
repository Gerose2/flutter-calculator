// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:math_expressions/math_expressions.dart';
import 'dart:math' as math;

void main() {
  runApp(const GeraldCalculatorApp());
}

class GeraldCalculatorApp extends StatefulWidget {
  const GeraldCalculatorApp({Key? key}) : super(key: key);

  @override
  State<GeraldCalculatorApp> createState() => _GeraldCalculatorAppState();
}

class _GeraldCalculatorAppState extends State<GeraldCalculatorApp> {
  Color _seedColor = const Color(0xFF2563EB);

  void _changeSeedColor(Color newColor) {
    setState(() {
      _seedColor = newColor;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gerald Calculator',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _seedColor,
          brightness: Brightness.light,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _seedColor,
          brightness: Brightness.dark,
        ),
      ),
      themeMode: ThemeMode.system,
      home: CalculatorScreen(onColorChanged: _changeSeedColor),
      debugShowCheckedModeBanner: false,
    );
  }
}

class CalculatorScreen extends StatefulWidget {
  final Function(Color) onColorChanged;

  const CalculatorScreen({Key? key, required this.onColorChanged}) : super(key: key);

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen>
    with SingleTickerProviderStateMixin {
  String _expression = '';
  String _result = '';
  bool _hasError = false;
  bool _isScientific = false;
  bool _isDegrees = false;
  late AnimationController _animationController;
  final List<String> _history = [];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _onButtonPressed(String value) {
    setState(() {
      _hasError = false;

      if (value == 'C') {
        _expression = '';
        _result = '';
      } else if (value == '=') {
        _calculateResult();
        if (_expression.isNotEmpty && !_hasError && _result.isNotEmpty) {
          _history.insert(0, '$_expression = $_result');
          if (_history.length > 10) _history.removeLast();
        }
      } else if (value == '⌫') {
        if (_expression.isNotEmpty) {
          // Handle multi-character deletions
          if (_expression.endsWith('sin(')) {
            _expression = _expression.substring(0, _expression.length - 4);
          } else if (_expression.endsWith('cos(')) {
            _expression = _expression.substring(0, _expression.length - 4);
          } else if (_expression.endsWith('tan(')) {
            _expression = _expression.substring(0, _expression.length - 4);
          } else if (_expression.endsWith('log(')) {
            _expression = _expression.substring(0, _expression.length - 4);
          } else if (_expression.endsWith('ln(')) {
            _expression = _expression.substring(0, _expression.length - 3);
          } else if (_expression.endsWith('sqrt(')) {
            _expression = _expression.substring(0, _expression.length - 5);
          } else if (_expression.endsWith(' mod ')) {
            _expression = _expression.substring(0, _expression.length - 5);
          } else {
            _expression = _expression.substring(0, _expression.length - 1);
          }
          _calculateResult();
        }
      } else if (value == '%') {
        _handlePercentage();
      } else if (value == '±') {
        _handleNegation();
      } else if (value == '1/x') {
        _handleReciprocal();
      } else if (value == 'sin') {
        _addFunction('sin(');
      } else if (value == 'cos') {
        _addFunction('cos(');
      } else if (value == 'tan') {
        _addFunction('tan(');
      } else if (value == 'log') {
        _addFunction('log(');
      } else if (value == 'ln') {
        _addFunction('ln(');
      } else if (value == 'x²') {
        _expression += '^2';
        _calculateResult();
      } else if (value == 'x³') {
        _expression += '^3';
        _calculateResult();
      } else if (value == '√') {
        _addFunction('sqrt(');
      } else if (value == 'π') {
        _expression += math.pi.toString();
        _calculateResult();
      } else if (value == 'e') {
        _expression += math.e.toString();
        _calculateResult();
      } else if (value == 'mod') {
        _expression += ' mod ';
        _calculateResult();
      } else if (value == 'DEG/RAD') {
        _isDegrees = !_isDegrees;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_isDegrees ? 'Degrees Mode' : 'Radians Mode'),
              duration: const Duration(seconds: 1),
            ),
          );
        }
        return;
      } else {
        _expression += value;
        _calculateResult();
      }
    });

    _animateButton();
  }

  void _addFunction(String function) {
    _expression += function;
  }

  void _animateButton() {
    if (_animationController.isAnimating) {
      return;
    }
    _animationController.forward().then((_) {
      _animationController.reverse();
    });
  }

  void _calculateResult() {
    try {
      if (_expression.isEmpty) {
        _result = '';
        return;
      }

      String expressionToEvaluate = _expression;

      // Replace display operators with math operators
      expressionToEvaluate = expressionToEvaluate.replaceAll('×', '*');
      expressionToEvaluate = expressionToEvaluate.replaceAll('÷', '/');
      expressionToEvaluate = expressionToEvaluate.replaceAll('−', '-');

      // Handle modulo operation
      expressionToEvaluate = _handleModuloOperation(expressionToEvaluate);

      // Handle trigonometric functions with degree/radian conversion
      if (_isDegrees) {
        expressionToEvaluate = _convertTrigonometricFunctions(expressionToEvaluate);
      }

      final parser = Parser();
      final parsedExpression = parser.parse(expressionToEvaluate);

      // Create context with additional functions
      final contextModel = ContextModel();
      _registerFunctions(contextModel);

      final evaluated =
          parsedExpression.evaluate(EvaluationType.REAL, contextModel);

      if (evaluated is double) {
        if (evaluated.isInfinite) {
          _result = 'Cannot divide by zero';
          _hasError = true;
        } else if (evaluated.isNaN) {
          _result = 'Invalid operation';
          _hasError = true;
        } else {
          _result = _formatResult(evaluated);
        }
      } else {
        _result = evaluated.toString();
      }
    } catch (e) {
      // Only show error if expression looks complete
      if (_expression.isEmpty ||
          _expression.endsWith('+') ||
          _expression.endsWith('-') ||
          _expression.endsWith('*') ||
          _expression.endsWith('/') ||
          _expression.endsWith('×') ||
          _expression.endsWith('÷') ||
          _expression.endsWith('−') ||
          _expression.endsWith('(') ||
          _expression.endsWith('^') ||
          _expression.endsWith(' mod ')) {
        _result = '';
      } else {
        _result = 'Error';
        _hasError = true;
      }
    }
  }

  String _handleModuloOperation(String expr) {
    // Convert "a mod b" to "a - (b * floor(a/b))" for the parser
    while (expr.contains(' mod ')) {
      final modIndex = expr.indexOf(' mod ');
      
      // Find the left operand (going backwards from mod)
      int leftStart = modIndex - 1;
      int parenCount = 0;
      while (leftStart >= 0) {
        if (expr[leftStart] == ')') {
          parenCount++;
        } else if (expr[leftStart] == '(') {
          parenCount--;
          if (parenCount < 0) break;
        } else if (parenCount == 0 && '+-*/^'.contains(expr[leftStart])) {
          leftStart++;
          break;
        }
        leftStart--;
      }
      if (leftStart < 0) leftStart = 0;
      
      // Find the right operand (going forwards from mod)
      int rightEnd = modIndex + 5; // Start after " mod "
      parenCount = 0;
      while (rightEnd < expr.length) {
        if (expr[rightEnd] == '(') {
          parenCount++;
        } else if (expr[rightEnd] == ')') {
          parenCount--;
          if (parenCount < 0) break;
        } else if (parenCount == 0 && '+-*/^'.contains(expr[rightEnd])) {
          break;
        }
        rightEnd++;
      }
      
      String leftOperand = expr.substring(leftStart, modIndex).trim();
      String rightOperand = expr.substring(modIndex + 5, rightEnd).trim();
      
      // Replace with modulo formula using floor function
      String replacement = '($leftOperand - ($rightOperand * floor($leftOperand / $rightOperand)))';
      
      expr = expr.substring(0, leftStart) + replacement + expr.substring(rightEnd);
    }
    
    return expr;
  }

  String _convertTrigonometricFunctions(String expr) {
    // Handle nested functions by processing from innermost to outermost
    String previous = '';
    String current = expr;
    
    while (previous != current) {
      previous = current;
      
      current = current.replaceAllMapped(RegExp(r'sin\(([^()]+)\)'), (m) {
        return 'sin((${m.group(1)})*${math.pi}/180)';
      });
      current = current.replaceAllMapped(RegExp(r'cos\(([^()]+)\)'), (m) {
        return 'cos((${m.group(1)})*${math.pi}/180)';
      });
      current = current.replaceAllMapped(RegExp(r'tan\(([^()]+)\)'), (m) {
        return 'tan((${m.group(1)})*${math.pi}/180)';
      });
    }
    
    return current;
  }

  void _registerFunctions(ContextModel contextModel) {
    // Register floor function for modulo operation
    // Register floor function for modulo operation using built-in Floor class
    contextModel.bindFunction(Floor(Variable('x')));
  }
  
  String _formatResult(double value) {
    // Handle very large or very small numbers with scientific notation
    if (value.abs() > 1e10 || (value != 0 && value.abs() < 1e-6)) {
      return value.toStringAsExponential(6);
    }
    
    // Format to fixed decimal places and remove trailing zeros
    String result = value.toStringAsFixed(10);
    
    // Remove trailing zeros
    result = result.replaceAll(RegExp(r'0+$'), '');
    
    // Remove trailing decimal point if present
    if (result.endsWith('.')) {
      result = result.substring(0, result.length - 1);
    }
    
    // Handle -0 edge case
    if (result == '-0') {
      result = '0';
    }
    
    return result;
  }

  void _handlePercentage() {
    try {
      if (_expression.isEmpty) return;

      String expressionToEvaluate = _expression
          .replaceAll('×', '*')
          .replaceAll('÷', '/')
          .replaceAll('−', '-');
      
      expressionToEvaluate = _handleModuloOperation(expressionToEvaluate);

      final parser = Parser();
      final contextModel = ContextModel();
      _registerFunctions(contextModel);

      final parsedExpression = parser.parse(expressionToEvaluate);
      final evaluated =
          parsedExpression.evaluate(EvaluationType.REAL, contextModel);

      if (evaluated is double && !evaluated.isNaN && !evaluated.isInfinite) {
        final percentValue = evaluated / 100;
        _expression = _formatResult(percentValue);
        _result = '';
        _calculateResult();
      } else {
        _result = 'Error';
        _hasError = true;
      }
    } catch (e) {
      _result = 'Error';
      _hasError = true;
    }
  }

  void _handleNegation() {
    if (_expression.isEmpty) {
      _expression = '-';
      return;
    }
    
    try {
      String expressionToEvaluate = _expression
          .replaceAll('×', '*')
          .replaceAll('÷', '/')
          .replaceAll('−', '-');
      
      expressionToEvaluate = _handleModuloOperation(expressionToEvaluate);

      final parser = Parser();
      final contextModel = ContextModel();
      _registerFunctions(contextModel);

      final parsedExpression = parser.parse(expressionToEvaluate);
      final evaluated =
          parsedExpression.evaluate(EvaluationType.REAL, contextModel);

      if (evaluated is double && !evaluated.isNaN && !evaluated.isInfinite) {
        _expression = _formatResult(-evaluated);
        _calculateResult();
      } else {
        // Fallback: wrap expression in parentheses with negation
        _expression = '-($_expression)';
        _calculateResult();
      }
    } catch (e) {
      // Fallback: wrap expression in parentheses with negation
      _expression = '-($_expression)';
      _calculateResult();
    }
  }

  void _handleReciprocal() {
    if (_expression.isEmpty) return;
    
    try {
      String expressionToEvaluate = _expression
          .replaceAll('×', '*')
          .replaceAll('÷', '/')
          .replaceAll('−', '-');
      
      expressionToEvaluate = _handleModuloOperation(expressionToEvaluate);

      final parser = Parser();
      final contextModel = ContextModel();
      _registerFunctions(contextModel);

      final parsedExpression = parser.parse(expressionToEvaluate);
      final evaluated =
          parsedExpression.evaluate(EvaluationType.REAL, contextModel);

      if (evaluated is double && !evaluated.isNaN && !evaluated.isInfinite && evaluated != 0) {
        final reciprocal = 1 / evaluated;
        _expression = _formatResult(reciprocal);
        _result = '';
        _calculateResult();
      } else {
        _result = 'Cannot divide by zero';
        _hasError = true;
      }
    } catch (e) {
      _result = 'Error';
      _hasError = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Gerald',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w300,
            letterSpacing: 2,
          ),
        ),
        actions: [
          IconButton(
            iconSize: 28,
            icon: const Icon(Icons.palette),
            onPressed: _showColorPicker,
            tooltip: 'Change Theme Color',
          ),
          IconButton(
            iconSize: 28,
            icon: const Icon(Icons.history),
            onPressed: _showHistory,
            tooltip: 'History',
          ),
          IconButton(
            iconSize: 28,
            icon: Icon(_isScientific ? Icons.science : Icons.calculate),
            onPressed: () {
              setState(() {
                _isScientific = !_isScientific;
              });
            },
            tooltip: 'Toggle Scientific Mode',
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [
                    const Color(0xFF1F2937),
                    const Color(0xFF111827),
                  ]
                : [
                    const Color(0xFFF3F4F6),
                    const Color(0xFFFFFFFF),
                  ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
            child: Column(
              children: [
                _buildDisplayArea(isDark),
                const SizedBox(height: 32),
                Expanded(
                  child: _isScientific
                      ? _buildScientificGrid(isDark)
                      : _buildBasicGrid(isDark),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDisplayArea(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2D3748) : const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF000000).withOpacity(isDark ? 0.3 : 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: Text(
              _expression.isEmpty ? '0' : _expression,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w400,
                color: isDark ? Colors.grey[300] : Colors.grey[700],
                fontFamily: 'Courier',
              ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: Text(
              _result.isEmpty
                  ? ''
                  : _hasError
                      ? _result
                      : '= $_result',
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w700,
                color: _hasError
                    ? Colors.red[400]
                    : Theme.of(context).colorScheme.primary,
                fontFamily: 'Courier',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBasicGrid(bool isDark) {
    final buttons = [
      ['C', '(', ')', '⌫'],
      ['7', '8', '9', '÷'],
      ['4', '5', '6', '×'],
      ['1', '2', '3', '−'],
      ['0', '.', '=', '+'],
      ['%', '±', '^', ''],
    ];

    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        childAspectRatio: 1.1,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemCount: buttons.fold<int>(0, (sum, row) => sum + row.length),
      itemBuilder: (context, index) {
        int row = index ~/ 4;
        int col = index % 4;
        String label = buttons[row][col];

        if (label.isEmpty) {
          return const SizedBox.shrink();
        }

        bool isOperator = ['÷', '×', '−', '+', '=', '^'].contains(label);
        bool isFunction = ['C', '⌫', '%', '±'].contains(label);
        bool isEquals = label == '=';

        return _buildButton(label, isOperator, isFunction, isEquals);
      },
    );
  }

  Widget _buildScientificGrid(bool isDark) {
    final buttons = [
      ['C', '(', ')', '⌫'],
      ['sin', 'cos', 'tan', '÷'],
      ['log', 'ln', 'x²', '×'],
      ['7', '8', '9', '−'],
      ['4', '5', '6', '+'],
      ['1', '2', '3', '='],
      ['0', '.', '^', 'x³'],
      ['π', 'e', 'mod', '√'],
      ['%', '±', '1/x', 'DEG/RAD'],
    ];

    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        childAspectRatio: 0.9,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemCount: buttons.fold<int>(0, (sum, row) => sum + row.length),
      itemBuilder: (context, index) {
        int row = index ~/ 4;
        int col = index % 4;
        String label = buttons[row][col];

        if (label.isEmpty) {
          return const SizedBox.shrink();
        }

        bool isOperator = ['÷', '×', '−', '+', '=', '^', 'mod'].contains(label);
        bool isFunction =
            ['C', '⌫', '%', '±', 'sin', 'cos', 'tan', 'log', 'ln', '√', 'x²', 'x³', '1/x', 'DEG/RAD'].contains(label);
        bool isEquals = label == '=';

        return _buildButton(label, isOperator, isFunction, isEquals);
      },
    );
  }

  Widget _buildButton(
    String label,
    bool isOperator,
    bool isFunction,
    bool isEquals,
  ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _onButtonPressed(label),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: _getButtonColor(label, isOperator, isFunction, isEquals),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF000000).withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: label.length > 2 ? 14 : 20,
                fontWeight: FontWeight.w600,
                color: _getButtonTextColor(label, isOperator, isFunction, isEquals),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _getButtonColor(String label, bool isOperator, bool isFunction, bool isEquals) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isEquals) {
      return Theme.of(context).colorScheme.primary;
    } else if (isOperator) {
      return isDark ? const Color(0xFF4B5563) : const Color(0xFFE5E7EB);
    } else if (isFunction) {
      return isDark ? const Color(0xFF374151) : const Color(0xFFD1D5DB);
    } else {
      return isDark ? const Color(0xFF3F4652) : const Color(0xFFF3F4F6);
    }
  }

  Color _getButtonTextColor(String label, bool isOperator, bool isFunction, bool isEquals) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isEquals) {
      return Colors.white;
    } else if (isOperator) {
      return Theme.of(context).colorScheme.primary;
    } else if (isFunction) {
      return Theme.of(context).colorScheme.primary;
    } else {
      return isDark ? Colors.white : Colors.black87;
    }
  }

  void _showColorPicker() {
    final colors = [
      const Color(0xFF2563EB), // Blue
      const Color(0xFFDC2626), // Red
      const Color(0xFF7C3AED), // Purple
      const Color(0xFF0891B2), // Cyan
      const Color(0xFF059669), // Green
      const Color(0xFFF59E0B), // Amber
      const Color(0xFFEC4899), // Pink
      const Color(0xFF06B6D4), // Light Blue
      const Color(0xFF8B5CF6), // Violet
      const Color(0xFFEF4444), // Red-Orange
    ];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choose Theme Color'),
        content: SizedBox(
          width: double.maxFinite,
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
            ),
            itemCount: colors.length,
            itemBuilder: (context, index) {
              return GestureDetector(
                onTap: () {
                  widget.onColorChanged(colors[index]);
                  Navigator.pop(context);
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: colors[index],
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: colors[index].withOpacity(0.5),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showHistory() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Calculation History'),
        content: _history.isEmpty
            ? const Text('No history yet')
            : SizedBox(
                width: double.maxFinite,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _history.length,
                  itemBuilder: (context, index) {
                    return ListTile(
                      title: Text(
                        _history[index],
                        style: const TextStyle(
                          fontSize: 14,
                          fontFamily: 'Courier',
                        ),
                      ),
                      onTap: () {
                        final parts = _history[index].split(' = ');
                        if (parts.isNotEmpty) {
                          setState(() {
                            _expression = parts[0];
                            _result = parts.length > 1 ? parts[1] : '';
                          });
                        }
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
        actions: [
          if (_history.isNotEmpty)
            TextButton(
              onPressed: () {
                setState(() {
                  _history.clear();
                });
                Navigator.pop(context);
              },
              child: const Text('Clear All'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}