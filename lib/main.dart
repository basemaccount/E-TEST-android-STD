
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (context) => ThemeProvider(),
      child: const WasteRecognitionApp(),
    ),
  );
}

// ===== THEME MANAGEMENT ===== //

class ThemeProvider with ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  void toggleTheme() {
    _themeMode = _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }
}

// ===== MAIN APPLICATION WIDGET ===== //

class WasteRecognitionApp extends StatelessWidget {
  const WasteRecognitionApp({super.key});

  @override
  Widget build(BuildContext context) {
    const Color primarySeedColor = Colors.green;

    final appTextTheme = TextTheme(
      displayLarge: GoogleFonts.oswald(fontSize: 57, fontWeight: FontWeight.bold),
      titleLarge: GoogleFonts.roboto(fontSize: 22, fontWeight: FontWeight.w500),
      bodyMedium: GoogleFonts.openSans(fontSize: 14),
      labelLarge: GoogleFonts.roboto(fontSize: 16, fontWeight: FontWeight.bold),
    );

    final baseTheme = ThemeData(
      useMaterial3: true,
      textTheme: appTextTheme,
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          textStyle: GoogleFonts.roboto(fontSize: 16, fontWeight: FontWeight.w500),
        ),
      ),
    );

    final lightTheme = baseTheme.copyWith(
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primarySeedColor,
        brightness: Brightness.light,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: primarySeedColor,
        foregroundColor: Colors.white,
        titleTextStyle: GoogleFonts.oswald(fontSize: 24, fontWeight: FontWeight.bold),
      ),
    );

    final darkTheme = baseTheme.copyWith(
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primarySeedColor,
        brightness: Brightness.dark,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.grey[900],
        foregroundColor: Colors.white,
        titleTextStyle: GoogleFonts.oswald(fontSize: 24, fontWeight: FontWeight.bold),
      ),
    );

    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp(
          title: 'Waste Scanner',
          theme: lightTheme,
          darkTheme: darkTheme,
          themeMode: themeProvider.themeMode,
          home: const HomePage(),
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}

// ===== HOME PAGE WIDGET ===== //

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();
  String _analysisResult = "Results will be shown here.";
  bool _isPicking = false;
  bool _isAnalyzing = false;
  Interpreter? _interpreter;
  List<String> _labels = [];

  @override
  void initState() {
    super.initState();
    _loadModel();
  }

  Future<void> _loadModel() async {
    try {
      final interpreterOptions = InterpreterOptions();
      _interpreter = await Interpreter.fromAsset('assets/model.tflite', options: interpreterOptions);
      final labelsData = await rootBundle.loadString('assets/labels.txt');
      _labels = labelsData.split('\n').where((label) => label.isNotEmpty).toList();
      setState(() {}); // Refresh UI after model is loaded
    } catch (e, s) {
      setState(() {
        _analysisResult = "Error loading model: $e\n$s";
      });
    }
  }

  Future<void> _pickImage() async {
    if (_isPicking) return;
    setState(() => _isPicking = true);

    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
        _analysisResult = "Analyzing image...";
      });
      await _analyzeImage(_selectedImage!);
    }

    setState(() => _isPicking = false);
  }

  Future<void> _takePhoto() async {
    if (_isPicking) return;
    setState(() => _isPicking = true);

    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.camera);
    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
        _analysisResult = "Analyzing photo...";
      });
      await _analyzeImage(_selectedImage!);
    }

    setState(() => _isPicking = false);
  }

  Future<void> _analyzeImage(File image) async {
    if (_interpreter == null || _labels.isEmpty) {
      setState(() => _analysisResult = "Model is not loaded yet.");
      return;
    }

    setState(() => _isAnalyzing = true);

    // Simulate a delay for analysis
    await Future.delayed(const Duration(seconds: 2));

    // #### MOCK ANALYSIS - REPLACE WITH YOUR LOGIC ####
    // This is a placeholder. In a real app, you would:
    // 1. Pre-process the image to the model's required input format (e.g., resize, normalize).
    //    (You might need a library like 'image' for this).
    // 2. Create an input tensor from the processed image data.
    // 3. Define an output tensor.
    // 4. Run inference: _interpreter.run(input, output);
    // 5. Post-process the output tensor to find the index with the highest probability.

    // For now, we'll just pick a random result.
    final random = Random();
    final randomLabel = _labels[random.nextInt(_labels.length)];
    final randomConfidence = (85 + random.nextDouble() * 15).toStringAsFixed(1);

    setState(() {
      _analysisResult = "Analysis complete:\nResult: [$randomLabel]\nConfidence: $randomConfidence%";
      _isAnalyzing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Waste Scanner'),
        actions: [
          IconButton(
            icon: Icon(themeProvider.themeMode == ThemeMode.dark ? Icons.light_mode : Icons.dark_mode),
            onPressed: () => themeProvider.toggleTheme(),
            tooltip: 'Toggle Theme',
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Card(
                elevation: 4.0,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Container(
                  height: 300,
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: _selectedImage != null
                      ? Image.file(_selectedImage!, fit: BoxFit.cover)
                      : const Center(
                          child: Icon(Icons.image_search, size: 80, color: Colors.grey),
                        ),
                ),
              ),
              const SizedBox(height: 24),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.photo_library),
                      onPressed: (_isPicking || _isAnalyzing) ? null : _pickImage,
                      label: const Text('Pick from Gallery'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.camera_alt),
                      onPressed: (_isPicking || _isAnalyzing) ? null : _takePhoto,
                      label: const Text('Take Photo'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Analysis Results Card
              Card(
                elevation: 2.0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Analysis Results",
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      if (_isAnalyzing)
                        const Center(child: CircularProgressIndicator())
                      else
                        Text(
                          _analysisResult,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 16),
                        ),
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
}
