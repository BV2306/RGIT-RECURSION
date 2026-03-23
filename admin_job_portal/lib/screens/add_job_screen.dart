import 'package:flutter/material.dart';
import '../services/firestore_service.dart';

class AddJobScreen extends StatefulWidget {
  const AddJobScreen({super.key});

  @override
  State<AddJobScreen> createState() => _AddJobScreenState();
}

class _AddJobScreenState extends State<AddJobScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firestoreService = FirestoreService();

  final _roleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _cgpaController = TextEditingController();
  final _skillInputController = TextEditingController();
  final _stipendController = TextEditingController();
  final _durationController = TextEditingController();

  String _selectedEmploymentType = 'Full-time';
  final List<String> _employmentTypes = ['Internship', 'Internship + PPO', 'Full-time'];

  String _selectedQualification = 'Undergrad';
  String _selectedField = 'BTech';
  final List<String> _selectedBranches = [];
  final List<String> _skills = [];
  bool _isLoading = false;
  String? _companyName;

  final List<String> _qualifications = ['Undergrad', 'Postgrad'];
  final List<String> _fields = ['BTech', 'MTech', 'MBA'];
  final List<String> _allBranches = [
    'CS',
    'IT',
    'CSAIML',
    'EXTC',
    'Mechanical',
    'Civil',
    'Electrical',
  ];

  @override
  void initState() {
    super.initState();
    _loadCompanyName();
  }

  Future<void> _loadCompanyName() async {
    final data = await _firestoreService.getRecruiterData();
    if (mounted && data != null) {
      setState(() {
        _companyName = data['company'] as String?;
      });
    }
  }

  Future<void> _submitJob() async {
    if (!_formKey.currentState!.validate()) return;

    if (_companyName == null || _companyName!.isEmpty) {
      _showSnackBar('Unable to determine company name. Please try again.');
      return;
    }

    if (_selectedBranches.isEmpty) {
      _showSnackBar('Please select at least one eligible branch.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _firestoreService.addJob(
        companyName: _companyName!,
        role: _roleController.text.trim(),
        jobDescription: _descriptionController.text.trim(),
        educationalQualification: _selectedQualification,
        fieldOfEducation: _selectedField,
        eligibleBranches: List<String>.from(_selectedBranches),
        skillsRequired: List<String>.from(_skills),
        cgpaCriteria: double.parse(_cgpaController.text.trim()),
        employmentType: _selectedEmploymentType,
        stipendOrSalary: _stipendController.text.trim(),
        internshipDuration: (_selectedEmploymentType != 'Full-time')
            ? _durationController.text.trim()
            : null,
      );

      if (mounted) {
        _showSnackBar('Job posted successfully!', isError: false);
        _resetForm();
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Failed to post job: ${e.toString()}');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _resetForm() {
    _roleController.clear();
    _descriptionController.clear();
    _cgpaController.clear();
    _skillInputController.clear();
    _stipendController.clear();
    _durationController.clear();
    setState(() {
      _selectedQualification = 'Undergrad';
      _selectedField = 'BTech';
      _selectedEmploymentType = 'Full-time';
      _selectedBranches.clear();
      _skills.clear();
    });
  }

  void _showSnackBar(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red[600] : Colors.green[600],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _addSkill() {
    final skill = _skillInputController.text.trim();
    if (skill.isNotEmpty && !_skills.contains(skill)) {
      setState(() {
        _skills.add(skill);
        _skillInputController.clear();
      });
    }
  }

  @override
  void dispose() {
    _roleController.dispose();
    _descriptionController.dispose();
    _cgpaController.dispose();
    _skillInputController.dispose();
    _stipendController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Text(
              'Post a New Job',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.blueGrey[800],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _companyName != null
                  ? 'Posting as $_companyName'
                  : 'Loading company info...',
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),

            // Role / Title
            _buildSectionLabel('Job Role / Title'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _roleController,
              validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
              decoration: _inputDecoration(
                label: 'e.g. SDE-1, Data Analyst',
                icon: Icons.badge_outlined,
              ),
            ),
            const SizedBox(height: 20),

            // Job Description
            _buildSectionLabel('Job Description'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _descriptionController,
              maxLines: 4,
              validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
              decoration: _inputDecoration(
                label: 'Describe the role, responsibilities...',
                icon: Icons.description_outlined,
              ),
            ),
            const SizedBox(height: 20),

            // Educational Qualification
            _buildSectionLabel('Educational Qualification'),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _selectedQualification,
              items: _qualifications
                  .map((q) => DropdownMenuItem(value: q, child: Text(q)))
                  .toList(),
              onChanged: (val) => setState(() => _selectedQualification = val!),
              decoration: _inputDecoration(
                label: 'Select qualification',
                icon: Icons.school_outlined,
              ),
            ),
            const SizedBox(height: 20),

            // Field of Education
            _buildSectionLabel('Field of Education'),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _selectedField,
              items: _fields
                  .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                  .toList(),
              onChanged: (val) => setState(() => _selectedField = val!),
              decoration: _inputDecoration(
                label: 'Select field',
                icon: Icons.menu_book_outlined,
              ),
            ),
            const SizedBox(height: 20),

            // Eligible Branches (multi-select chips)
            _buildSectionLabel('Eligible Branches'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _allBranches.map((branch) {
                final isSelected = _selectedBranches.contains(branch);
                return FilterChip(
                  label: Text(branch),
                  selected: isSelected,
                  selectedColor: Colors.blueAccent.withValues(alpha: 0.2),
                  checkmarkColor: Colors.blueAccent,
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedBranches.add(branch);
                      } else {
                        _selectedBranches.remove(branch);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Skills Required (tag input)
            _buildSectionLabel('Skills Required'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _skillInputController,
                    decoration: _inputDecoration(
                      label: 'e.g. Flutter, Python',
                      icon: Icons.code,
                    ),
                    onFieldSubmitted: (_) => _addSkill(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _addSkill,
                  icon: const Icon(Icons.add),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
            if (_skills.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _skills.map((skill) {
                  return Chip(
                    label: Text(skill),
                    onDeleted: () {
                      setState(() => _skills.remove(skill));
                    },
                    backgroundColor: Colors.orange.shade50,
                    deleteIconColor: Colors.orange[700],
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 20),

            // Min CGPA
            _buildSectionLabel('Minimum CGPA'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _cgpaController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Required';
                final val = double.tryParse(v.trim());
                if (val == null || val < 0 || val > 10) return 'Enter a valid CGPA (0-10)';
                return null;
              },
              decoration: _inputDecoration(
                label: 'e.g. 7.0',
                icon: Icons.grade_outlined,
              ),
            ),
            const SizedBox(height: 20),

            // Employment Type
            _buildSectionLabel('Employment Type'),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _selectedEmploymentType,
              items: _employmentTypes
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (val) => setState(() => _selectedEmploymentType = val!),
              decoration: _inputDecoration(
                label: 'Select employment type',
                icon: Icons.work_outline,
              ),
            ),
            const SizedBox(height: 20),

            // Stipend / Salary
            _buildSectionLabel('Stipend / Salary'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _stipendController,
              validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
              decoration: _inputDecoration(
                label: 'e.g. 10 LPA, 30k/month',
                icon: Icons.payments_outlined,
              ),
            ),
            const SizedBox(height: 20),

            // Duration (Conditional)
            if (_selectedEmploymentType != 'Full-time') ...[
              _buildSectionLabel('Duration of Internship'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _durationController,
                validator: (v) {
                  if (_selectedEmploymentType != 'Full-time' &&
                      (v == null || v.trim().isEmpty)) {
                    return 'Required for internships';
                  }
                  return null;
                },
                decoration: _inputDecoration(
                  label: 'e.g. 6 Months',
                  icon: Icons.timer_outlined,
                ),
              ),
              const SizedBox(height: 20),
            ],
            const SizedBox(height: 32),

            // Submit Button
            ElevatedButton(
              onPressed: _isLoading ? null : _submitJob,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                backgroundColor: Colors.blueAccent,
                foregroundColor: Colors.white,
                elevation: 2,
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text(
                      'Post Job',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                    ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: Colors.blueGrey[700],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.blueAccent, width: 2),
      ),
    );
  }
}
