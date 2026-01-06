// ==========================================
// MADE BY: MUHAMMAD HAZIQ IRFAN BIN AZMAN
// STUDENT ID: S72327
// UNI FIX - UNIVERSITY MAINTENANCE REPORTING APP
// CSM3114 - FRAMEWORK-BASED MOBILE APP DEVELOPMENT (K1)
// ==========================================

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:convert'; // For Base64 encoding/decoding
import 'dart:io';
import 'dart:typed_data';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';

// ==========================================
// 1. DATA MODELS & BUSINESS LOGIC
// ==========================================

class MaintenanceReport {
  final String id;
  final String title;
  final String location;
  final String category;
  final String description;
  final DateTime timestamp;
  String status;
  final List<String> images;

  MaintenanceReport({
    required this.id,
    required this.title,
    required this.location,
    required this.category,
    required this.description,
    required this.timestamp,
    this.status = 'Pending',
    this.images = const [],
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'location': location,
      'category': category,
      'description': description,
      'timestamp': timestamp.toIso8601String(),
      'status': status,
      'images': images,
    };
  }

  factory MaintenanceReport.fromJson(Map<String, dynamic> json) {
    List<String> loadedImages = [];
    if (json['images'] != null) {
      loadedImages = List<String>.from(json['images']);
    } else if (json['imageBase64'] != null) {
      loadedImages.add(json['imageBase64']);
    }

    return MaintenanceReport(
      id: json['id'],
      title: json['title'],
      location: json['location'],
      category: json['category'],
      description: json['description'],
      timestamp: DateTime.parse(json['timestamp']),
      status: json['status'],
      images: loadedImages,
    );
  }
}

// ==========================================
// 2. THEME & CONSTANTS
// ==========================================

class AppColors {
  static const Color minskPurple = Color(0xFF49307C);
  static const Color techOrange = Color(0xFFED8B00);
  static const Color backgroundGrey = Color(0xFFF5F5F5);
  static const Color successGreen = Color(0xFF4CAF50);
  static const Color errorRed = Color(0xFFD32F2F);
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const UniFixApp());
}

// ==========================================
// 3. ROOT WIDGET
// ==========================================

class UniFixApp extends StatelessWidget {
  const UniFixApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UniFix',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: AppColors.minskPurple,
        scaffoldBackgroundColor: AppColors.backgroundGrey,
        colorScheme: ColorScheme.fromSwatch().copyWith(
          primary: AppColors.minskPurple,
          secondary: AppColors.techOrange,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.minskPurple,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: AppColors.techOrange,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        useMaterial3: false,
      ),
      home: const MainScreenController(),
    );
  }
}

// ==========================================
// 4. MAIN SCREEN CONTROLLER
// ==========================================

class MainScreenController extends StatefulWidget {
  const MainScreenController({super.key});

  @override
  State<MainScreenController> createState() => _MainScreenControllerState();
}

class _MainScreenControllerState extends State<MainScreenController> {
  List<MaintenanceReport> _reports = [];
  bool _isLoading = true;

  // Profile State
  String _userName = "Muhammad Haziq Irfan bin Azman";
  String _userMatric = "S72327";
  String? _userProfileImageBase64;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();

    final String? reportsJson = prefs.getString('reports');
    if (reportsJson != null) {
      final List<dynamic> decodedList = jsonDecode(reportsJson);
      _reports = decodedList
          .map((item) => MaintenanceReport.fromJson(item))
          .toList();
    } else {
      _reports = [
        MaintenanceReport(
          id: '1',
          title: 'Broken Projector',
          location: 'DK-201',
          category: 'Electrical',
          description: 'Projector keeps flickering.',
          timestamp: DateTime.now().subtract(const Duration(days: 1)),
          status: 'In Progress',
        ),
      ];
      _saveReports();
    }

    if (prefs.containsKey('userName')) {
      _userName = prefs.getString('userName') ?? _userName;
      _userMatric = prefs.getString('userMatric') ?? _userMatric;
      _userProfileImageBase64 = prefs.getString('userProfileImageBase64');
    }

    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _saveReports() async {
    final prefs = await SharedPreferences.getInstance();
    final String encodedList = jsonEncode(
      _reports.map((r) => r.toJson()).toList(),
    );
    await prefs.setString('reports', encodedList);
  }

  Future<void> _updateProfile(
    String name,
    String matric,
    String? base64Image,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userName = name;
      _userMatric = matric;
      _userProfileImageBase64 = base64Image;
    });
    await prefs.setString('userName', name);
    await prefs.setString('userMatric', matric);
    if (base64Image != null) {
      await prefs.setString('userProfileImageBase64', base64Image);
    }
  }

  void _addNewReport(MaintenanceReport report) {
    setState(() => _reports.insert(0, report));
    _saveReports();
  }

  void _updateReport(MaintenanceReport updatedReport) {
    setState(() {
      final index = _reports.indexWhere((r) => r.id == updatedReport.id);
      if (index != -1) _reports[index] = updatedReport;
    });
    _saveReports();
  }

  void _deleteReport(String id) {
    setState(() => _reports.removeWhere((r) => r.id == id));
    _saveReports();
  }

  int get _pendingCount => _reports.where((r) => r.status == 'Pending').length;
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final List<Widget> pages = [
      DashboardScreen(
        reports: _reports,
        onDelete: _deleteReport,
        onEdit: (report) async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddReportScreen(reportToEdit: report),
            ),
          );
          if (result != null && result is MaintenanceReport) {
            _updateReport(result);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Report updated!'),
                  backgroundColor: AppColors.minskPurple,
                ),
              );
            }
          }
        },
      ),
      ProfileScreen(
        reportCount: _reports.length,
        pendingCount: _pendingCount,
        userName: _userName,
        userMatric: _userMatric,
        userProfileImage: _userProfileImageBase64,
        onEditProfile: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => EditProfileScreen(
                currentName: _userName,
                currentMatric: _userMatric,
                currentImage: _userProfileImageBase64,
              ),
            ),
          );
          if (result != null && result is Map<String, dynamic>) {
            _updateProfile(result['name'], result['matric'], result['image']);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Profile updated!'),
                  backgroundColor: AppColors.successGreen,
                ),
              );
            }
          }
        },
      ),
    ];

    return Scaffold(
      body: pages[_selectedIndex],
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton(
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AddReportScreen(),
                  ),
                );
                if (result != null && result is MaintenanceReport) {
                  _addNewReport(result);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Report submitted!'),
                        backgroundColor: AppColors.successGreen,
                      ),
                    );
                  }
                }
              },
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        selectedItemColor: AppColors.minskPurple,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

// ==========================================
// 5. SCREEN 1: DASHBOARD
// ==========================================

class DashboardScreen extends StatelessWidget {
  final List<MaintenanceReport> reports;
  final Function(String) onDelete;
  final Function(MaintenanceReport) onEdit;

  const DashboardScreen({
    super.key,
    required this.reports,
    required this.onDelete,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('UniFix Dashboard'), centerTitle: true),
      body: reports.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 80,
                    color: Colors.grey[300],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "No reports yet. Good job!",
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: reports.length,
              itemBuilder: (context, index) {
                final report = reports[index];
                return ReportCard(
                  report: report,
                  onEdit: () => onEdit(report),
                  onDelete: () => _confirmDelete(context, report.id),
                );
              },
            ),
    );
  }

  void _confirmDelete(BuildContext context, String id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Report?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              onDelete(id);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Report deleted.'),
                  backgroundColor: AppColors.errorRed,
                ),
              );
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.errorRed),
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 6. SCREEN 2: ADD/EDIT REPORT FORM
// ==========================================

class AddReportScreen extends StatefulWidget {
  final MaintenanceReport? reportToEdit;

  const AddReportScreen({super.key, this.reportToEdit});

  @override
  State<AddReportScreen> createState() => _AddReportScreenState();
}

class _AddReportScreenState extends State<AddReportScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _titleController;
  late TextEditingController _locationController;
  late TextEditingController _descriptionController;
  String? _category;
  String? _status;
  List<String> _selectedImages = [];

  final List<String> _categories = [
    'Electrical',
    'Plumbing',
    'Civil',
    'Furniture',
    'IT/Network',
  ];
  final List<String> _statuses = ['Pending', 'In Progress', 'Resolved'];

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.reportToEdit?.title ?? '',
    );
    _locationController = TextEditingController(
      text: widget.reportToEdit?.location ?? '',
    );
    _descriptionController = TextEditingController(
      text: widget.reportToEdit?.description ?? '',
    );
    _category = widget.reportToEdit?.category;
    _status = widget.reportToEdit?.status ?? 'Pending';
    _selectedImages = widget.reportToEdit?.images ?? [];
  }

  Future<void> _pickImages() async {
    final ImagePicker picker = ImagePicker();
    final List<XFile> images = await picker.pickMultiImage();

    if (images.isNotEmpty) {
      for (var img in images) {
        final bytes = await img.readAsBytes();
        setState(() {
          _selectedImages.add(base64Encode(bytes));
        });
      }
    }
  }

  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  void _submitForm() {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      final report = MaintenanceReport(
        id:
            widget.reportToEdit?.id ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        title: _titleController.text,
        location: _locationController.text,
        category: _category!,
        description: _descriptionController.text,
        timestamp: widget.reportToEdit?.timestamp ?? DateTime.now(),
        status: _status!,
        images: _selectedImages,
      );

      Navigator.pop(context, report);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.reportToEdit != null ? 'Edit Report' : 'New Report'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                "Attached Photos (${_selectedImages.length})",
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 120,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _selectedImages.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return GestureDetector(
                        onTap: _pickImages,
                        child: Container(
                          width: 100,
                          margin: const EdgeInsets.only(right: 10),
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey[400]!),
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_a_photo, color: Colors.grey),
                              SizedBox(height: 4),
                              Text(
                                "Add",
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    } else {
                      final imageIndex = index - 1;
                      return Stack(
                        children: [
                          Container(
                            width: 100,
                            margin: const EdgeInsets.only(right: 10),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey[300]!),
                              image: DecorationImage(
                                image: MemoryImage(
                                  base64Decode(_selectedImages[imageIndex]),
                                ),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          Positioned(
                            top: 4,
                            right: 14,
                            child: GestureDetector(
                              onTap: () => _removeImage(imageIndex),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 14,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    }
                  },
                ),
              ),
              const SizedBox(height: 20),

              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Issue Title'),
                validator: (val) => val!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 15),
              DropdownButtonFormField<String>(
                value: _category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: _categories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (val) => setState(() => _category = val),
                validator: (val) => val == null ? 'Required' : null,
              ),
              const SizedBox(height: 15),
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(labelText: 'Location'),
                validator: (val) => val!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 15),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 3,
                validator: (val) => val!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 15),
              if (widget.reportToEdit != null)
                DropdownButtonFormField<String>(
                  value: _status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: _statuses
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (val) => setState(() => _status = val),
                ),
              const SizedBox(height: 25),
              ElevatedButton(
                onPressed: _submitForm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.techOrange,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: Text(
                  widget.reportToEdit != null ? 'UPDATE' : 'SUBMIT',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================
// 7. SCREEN 3: PROFILE & EDIT PROFILE
// ==========================================

class ProfileScreen extends StatelessWidget {
  final int reportCount;
  final int pendingCount;
  final String userName;
  final String userMatric;
  final String? userProfileImage;
  final VoidCallback onEditProfile;

  const ProfileScreen({
    super.key,
    required this.reportCount,
    required this.pendingCount,
    required this.userName,
    required this.userMatric,
    this.userProfileImage,
    required this.onEditProfile,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          IconButton(icon: const Icon(Icons.edit), onPressed: onEditProfile),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.minskPurple,
                  image: userProfileImage != null
                      ? DecorationImage(
                          image: MemoryImage(base64Decode(userProfileImage!)),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: userProfileImage == null
                    ? const Icon(Icons.person, size: 60, color: Colors.white)
                    : null,
              ),
              const SizedBox(height: 16),
              Text(
                userName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                userMatric,
                style: const TextStyle(color: Colors.grey, fontSize: 16),
              ),
              const SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildStatItem("Total Reports", reportCount.toString()),
                  _buildStatItem(
                    "Pending",
                    pendingCount.toString(),
                    isAlert: pendingCount > 0,
                  ),
                ],
              ),
              const Spacer(),
              const Text("UniFix v1.5", style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String count, {bool isAlert = false}) {
    return Column(
      children: [
        Text(
          count,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: isAlert ? AppColors.techOrange : AppColors.minskPurple,
          ),
        ),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
      ],
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  final String currentName;
  final String currentMatric;
  final String? currentImage;

  const EditProfileScreen({
    super.key,
    required this.currentName,
    required this.currentMatric,
    this.currentImage,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _matricController;
  String? _selectedImageBase64;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.currentName);
    _matricController = TextEditingController(text: widget.currentMatric);
    _selectedImageBase64 = widget.currentImage;
  }

  Future<void> _pickProfileImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      final bytes = await image.readAsBytes();
      setState(() => _selectedImageBase64 = base64Encode(bytes));
    }
  }

  void _saveProfile() {
    if (_formKey.currentState!.validate()) {
      Navigator.pop(context, {
        'name': _nameController.text,
        'matric': _matricController.text,
        'image': _selectedImageBase64,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              GestureDetector(
                onTap: _pickProfileImage,
                child: Stack(
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.grey[300],
                        image: _selectedImageBase64 != null
                            ? DecorationImage(
                                image: MemoryImage(
                                  base64Decode(_selectedImageBase64!),
                                ),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: _selectedImageBase64 == null
                          ? const Icon(
                              Icons.camera_alt,
                              size: 50,
                              color: Colors.grey,
                            )
                          : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: AppColors.techOrange,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.edit,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Full Name'),
                validator: (val) => val!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 15),
              TextFormField(
                controller: _matricController,
                decoration: const InputDecoration(labelText: 'Matric Number'),
                validator: (val) => val!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.techOrange,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text(
                    'SAVE CHANGES',
                    style: TextStyle(fontWeight: FontWeight.bold),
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

// ==========================================
// 8. SCREEN: FULL IMAGE VIEWER (FIXED ALIGNMENT)
// ==========================================

class FullImageScreen extends StatefulWidget {
  final List<String> images;
  final int initialIndex;

  const FullImageScreen({
    super.key,
    required this.images,
    this.initialIndex = 0,
  });

  @override
  State<FullImageScreen> createState() => _FullImageScreenState();
}

class _FullImageScreenState extends State<FullImageScreen> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  void _nextPage() {
    if (_currentIndex < widget.images.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _previousPage() {
    if (_currentIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        title: Text(
          "Image ${_currentIndex + 1} of ${widget.images.length}",
          style: const TextStyle(color: Colors.white),
        ),
      ),
      body: Stack(
        alignment: Alignment.center,
        children: [
          // 1. The Image PageView
          PageView.builder(
            controller: _pageController,
            itemCount: widget.images.length,
            onPageChanged: (index) {
              setState(() => _currentIndex = index);
            },
            itemBuilder: (context, index) {
              return Center(
                child: InteractiveViewer(
                  panEnabled: true,
                  minScale: 0.5,
                  maxScale: 4.0,
                  child: Image.memory(
                    base64Decode(widget.images[index]),
                    fit: BoxFit.contain,
                  ),
                ),
              );
            },
          ),

          // 2. Left Arrow (Fixed Alignment)
          if (_currentIndex > 0)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 10),
                child: IconButton(
                  onPressed: _previousPage,
                  icon: const Icon(
                    Icons.arrow_circle_left,
                    color: Colors.white,
                    size: 50,
                  ),
                ),
              ),
            ),

          // 3. Right Arrow (Fixed Alignment)
          if (_currentIndex < widget.images.length - 1)
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 10),
                child: IconButton(
                  onPressed: _nextPage,
                  icon: const Icon(
                    Icons.arrow_circle_right,
                    color: Colors.white,
                    size: 50,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ==========================================
// 9. CUSTOM WIDGETS
// ==========================================

class ReportCard extends StatelessWidget {
  final MaintenanceReport report;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const ReportCard({
    super.key,
    required this.report,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Chip(
                  label: Text(
                    report.category,
                    style: const TextStyle(color: Colors.white, fontSize: 10),
                  ),
                  backgroundColor: AppColors.minskPurple,
                  padding: EdgeInsets.zero,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') onEdit();
                    if (value == 'delete') onDelete();
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit),
                          SizedBox(width: 8),
                          Text('Edit'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Delete'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),

            if (report.images.isNotEmpty)
              Container(
                margin: const EdgeInsets.symmetric(vertical: 8),
                height: 200,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Stack(
                  children: [
                    PageView.builder(
                      itemCount: report.images.length,
                      itemBuilder: (context, index) {
                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => FullImageScreen(
                                  images: report.images,
                                  initialIndex: index,
                                ),
                              ),
                            );
                          },
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.memory(
                              base64Decode(report.images[index]),
                              fit: BoxFit.cover,
                              width: double.infinity,
                            ),
                          ),
                        );
                      },
                    ),
                    if (report.images.length > 1)
                      Positioned(
                        bottom: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.6),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            "${report.images.length} photos",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

            const SizedBox(height: 8),
            Text(
              report.title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.location_on, size: 14, color: Colors.grey),
                const SizedBox(width: 4),
                Text(
                  report.location,
                  style: const TextStyle(color: Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 8),
            StatusChip(status: report.status),
            const SizedBox(height: 8),
            Text(
              report.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    Color color = status == 'Resolved'
        ? AppColors.successGreen
        : (status == 'In Progress' ? AppColors.techOrange : Colors.red);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
