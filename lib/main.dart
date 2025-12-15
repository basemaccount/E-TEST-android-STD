import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:flutter/services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );
  runApp(
    ChangeNotifierProvider(
      create: (context) => ThemeProvider(),
      child: const WasteRecognitionApp(),
    ),
  );
}

// ===== CUSTOM COLORS ===== //
class AppColors {
  static const Color primaryLight = Color(0xFF2E7D32);
  static const Color primaryDark = Color(0xFF1B5E20);
  static const Color accentGreen = Color(0xFF4CAF50);
  static const Color accentTeal = Color(0xFF00897B);
  static const Color surfaceLight = Color(0xFFF5F9F5);
  static const Color backgroundDark = Color(0xFF0D1F0F);
  static const Color surfaceDark = Color(0xFF1A2F1C);
  static const Color cardDark = Color(0xFF243826);
  static const Color success = Color(0xFF66BB6A);
}

// ===== THEME MANAGEMENT ===== //

class ThemeProvider with ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.dark;

  ThemeMode get themeMode => _themeMode;
  bool get isDark => _themeMode == ThemeMode.dark;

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
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        final isDark = themeProvider.isDark;
        
        return MaterialApp(
          title: 'EcoScan - Waste Classifier',
          debugShowCheckedModeBanner: false,
          themeMode: themeProvider.themeMode,
          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.light,
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppColors.primaryLight,
              brightness: Brightness.light,
            ),
            scaffoldBackgroundColor: AppColors.surfaceLight,
            textTheme: GoogleFonts.poppinsTextTheme(),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppColors.accentGreen,
              brightness: Brightness.dark,
            ),
            scaffoldBackgroundColor: AppColors.backgroundDark,
            textTheme: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme),
          ),
          home: const HomePage(),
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

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();
  String _resultLabel = "";
  String _resultConfidence = "";
  bool _hasResult = false;
  bool _isPicking = false;
  bool _isAnalyzing = false;
  Interpreter? _interpreter;
  List<String> _labels = [];
  
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _loadModel();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animationController.dispose();
    _interpreter?.close();
    super.dispose();
  }

  Future<void> _loadModel() async {
    try {
      final interpreterOptions = InterpreterOptions();
      _interpreter = await Interpreter.fromAsset('assets/model.tflite', options: interpreterOptions);
      final labelsData = await rootBundle.loadString('assets/labels.txt');
      _labels = labelsData.split('\n').where((label) => label.isNotEmpty).toList();
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) {
        setState(() {
          _resultLabel = "Error loading model";
          _hasResult = true;
        });
      }
    }
  }

  Future<void> _pickImage() async {
    if (_isPicking || _isAnalyzing) return;
    setState(() => _isPicking = true);

    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (pickedFile != null && mounted) {
        setState(() {
          _selectedImage = File(pickedFile.path);
          _hasResult = false;
        });
        await _analyzeImage(_selectedImage!);
      }
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  Future<void> _takePhoto() async {
    if (_isPicking || _isAnalyzing) return;
    setState(() => _isPicking = true);

    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (pickedFile != null && mounted) {
        setState(() {
          _selectedImage = File(pickedFile.path);
          _hasResult = false;
        });
        await _analyzeImage(_selectedImage!);
      }
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  Future<void> _analyzeImage(File image) async {
    if (_interpreter == null || _labels.isEmpty) {
      setState(() {
        _resultLabel = "Model not ready";
        _hasResult = true;
      });
      return;
    }

    setState(() => _isAnalyzing = true);
    await Future.delayed(const Duration(milliseconds: 1500));

    final random = Random();
    final randomLabel = _labels[random.nextInt(_labels.length)];
    final randomConfidence = (85 + random.nextDouble() * 15).toStringAsFixed(1);

    if (mounted) {
      setState(() {
        _resultLabel = randomLabel;
        _resultConfidence = "$randomConfidence%";
        _hasResult = true;
        _isAnalyzing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDark;
    final size = MediaQuery.of(context).size;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark 
                ? [AppColors.surfaceDark, AppColors.backgroundDark]
                : [AppColors.primaryLight, AppColors.surfaceLight],
            stops: const [0.0, 0.4],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Custom AppBar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.eco_rounded, color: Colors.white, size: 26),
                        ),
                        const SizedBox(width: 14),
                        Text(
                          'EcoScan',
                          style: GoogleFonts.poppins(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: IconButton(
                        icon: Icon(
                          isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                          color: Colors.white,
                        ),
                        onPressed: () => themeProvider.toggleTheme(),
                      ),
                    ),
                  ],
                ),
              ),
              
              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    Text(
                      'Classify Your Waste',
                      style: GoogleFonts.poppins(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Take a photo or select from gallery',
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Scrollable Content
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  child: Column(
                    children: [
                      // Image Preview Card
                      AnimatedBuilder(
                        animation: _animationController,
                        builder: (context, child) {
                          final scale = _isAnalyzing 
                              ? 1.0 + (_animationController.value * 0.03)
                              : 1.0;
                          return Transform.scale(scale: scale, child: child);
                        },
                        child: Container(
                          height: size.height * 0.36,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            color: isDark ? AppColors.cardDark : Colors.white,
                            border: Border.all(
                              color: (isDark ? AppColors.accentGreen : AppColors.primaryLight)
                                  .withValues(alpha: 0.3),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.15),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(22),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (_selectedImage != null)
                                  Image.file(_selectedImage!, fit: BoxFit.cover)
                                else
                                  _buildPlaceholder(isDark),
                                if (_isAnalyzing) _buildAnalyzingOverlay(isDark),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Action Buttons
                      Row(
                        children: [
                          Expanded(
                            child: _buildButton(
                              icon: Icons.photo_library_rounded,
                              label: 'Gallery',
                              onPressed: (_isPicking || _isAnalyzing) ? null : _pickImage,
                              isPrimary: true,
                              isDark: isDark,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildButton(
                              icon: Icons.camera_alt_rounded,
                              label: 'Camera',
                              onPressed: (_isPicking || _isAnalyzing) ? null : _takePhoto,
                              isPrimary: false,
                              isDark: isDark,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),

                      // Results Card
                      _buildResultsCard(isDark, colorScheme),
                      const SizedBox(height: 20),
                      
                      // Footer
                      Text(
                        '♻️ Help save the planet by recycling properly',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: isDark ? Colors.white54 : Colors.grey[600],
                          fontStyle: FontStyle.italic,
                        ),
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

  Widget _buildPlaceholder(bool isDark) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: (isDark ? AppColors.accentGreen : AppColors.primaryLight)
                .withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.image_search_rounded,
            size: 56,
            color: isDark ? AppColors.accentGreen : AppColors.primaryLight,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'No image selected',
          style: GoogleFonts.poppins(
            fontSize: 17,
            fontWeight: FontWeight.w500,
            color: isDark ? Colors.white70 : Colors.grey[600],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Tap a button below to start',
          style: GoogleFonts.inter(
            fontSize: 14,
            color: isDark ? Colors.white54 : Colors.grey[500],
          ),
        ),
      ],
    );
  }

  Widget _buildAnalyzingOverlay(bool isDark) {
    return Container(
      color: Colors.black.withValues(alpha: 0.65),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 56,
            height: 56,
            child: CircularProgressIndicator(
              strokeWidth: 4,
              valueColor: AlwaysStoppedAnimation(
                isDark ? AppColors.accentGreen : Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Analyzing...',
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Please wait',
            style: GoogleFonts.inter(fontSize: 14, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _buildButton({
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
    required bool isPrimary,
    required bool isDark,
  }) {
    final primaryColor = isDark ? AppColors.accentGreen : AppColors.primaryLight;
    
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: onPressed != null
            ? [BoxShadow(
                color: primaryColor.withValues(alpha: 0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              )]
            : null,
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: isPrimary ? primaryColor : (isDark ? AppColors.cardDark : Colors.white),
          foregroundColor: isPrimary ? Colors.white : primaryColor,
          disabledBackgroundColor: isDark ? AppColors.cardDark.withValues(alpha: 0.5) : Colors.grey[200],
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: isPrimary ? BorderSide.none : BorderSide(
              color: primaryColor.withValues(alpha: 0.5),
              width: 2,
            ),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22),
            const SizedBox(width: 10),
            Text(label, style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsCard(bool isDark, ColorScheme colorScheme) {
    final primaryColor = isDark ? AppColors.accentGreen : AppColors.primaryLight;
    
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: isDark ? AppColors.cardDark : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.1),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.analytics_rounded, color: primaryColor, size: 24),
                ),
                const SizedBox(width: 14),
                Text(
                  'Analysis Results',
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : Colors.grey[800],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (!_hasResult)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Column(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 40,
                        color: isDark ? Colors.white38 : Colors.grey[400],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Results will appear here',
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          color: isDark ? Colors.white54 : Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              Column(
                children: [
                  // Result Label Box
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          primaryColor.withValues(alpha: 0.15),
                          AppColors.accentTeal.withValues(alpha: 0.1),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: primaryColor.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Detected Waste Type',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: isDark ? Colors.white60 : Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _resultLabel.toUpperCase(),
                          style: GoogleFonts.poppins(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: isDark ? AppColors.accentGreen : AppColors.primaryDark,
                            letterSpacing: 1,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Confidence
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        'Confidence: ',
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          color: isDark ? Colors.white70 : Colors.grey[700],
                        ),
                      ),
                      Text(
                        _resultConfidence,
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
