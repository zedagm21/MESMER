import 'package:flutter/material.dart';
import '../services/assessment_service.dart';
import '../models/assessment.dart';
import '../theme/app_theme2.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class BaselineDiagnosisForm extends StatefulWidget {
  final String coachId;
  final String coachName;
  final String enterpriseId;
  final String enterpriseName;
  final Assessment? existingAssessment; // for editing

  const BaselineDiagnosisForm({
    super.key,
    required this.coachId,
    required this.coachName,
    required this.enterpriseId,
    required this.enterpriseName,
    this.existingAssessment,
  });

  @override
  State<BaselineDiagnosisForm> createState() => _BaselineDiagnosisFormState();
}

class _BaselineDiagnosisFormState extends State<BaselineDiagnosisForm> {
  final _formKey = GlobalKey<FormState>();
  final _assessmentService = AssessmentService();
  int _currentStep = 0;
  bool _isLoading = false;
  bool _isEditing = false;

  DateTime _assessmentDate = DateTime.now();
  String _assessmentType = 'Baseline';
  final List<String> _assessmentTypes = ['Baseline', 'Quarterly', 'Follow-up'];

  // Finance checkboxes
  final Map<String, bool> _financeItems = {
    'Keeps bookkeeping': false,
    'Tracks daily expenses': false,
    'Uses bank account': false,
    'Has financial plan': false,
    'Uses digital payment': false,
  };
  String? _financeOther;

  // Marketing checkboxes
  final Map<String, bool> _marketingItems = {
    'Uses social media': false,
    'Has pricing strategy': false,
    'Keeps customer records': false,
    'Has branding': false,
    'Conducts promotion': false,
  };
  String? _marketingOther;

  // HR checkboxes
  final Map<String, bool> _hrItems = {
    'Written contracts': false,
    'Employee training': false,
    'Salary records': false,
    'Performance evaluation': false,
  };
  String? _hrOther;

  // Operations checkboxes
  final Map<String, bool> _operationsItems = {
    'Inventory tracking': false,
    'Quality control': false,
    'Supplier contracts': false,
    'Production planning': false,
  };
  String? _operationsOther;

  // Governance checkboxes
  final Map<String, bool> _governanceItems = {
    'Clear business structure': false,
    'Strategic planning': false,
    'Regular meetings': false,
    'Compliance with tax': false,
  };
  String? _governanceOther;

  final _strengthsController = TextEditingController();
  final _weaknessesController = TextEditingController();
  final _recommendationsController = TextEditingController();

  final Map<String, bool> _challenges = {
    'Access to finance': false,
    'Marketing': false,
    'Staff management': false,
    'Operations': false,
    'Business planning': false,
    'Technology adoption': false,
  };
  String? _challengeOther;
  final _otherChallengeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.existingAssessment != null) {
      _isEditing = true;
      final a = widget.existingAssessment!;
      _assessmentDate = a.date;
      _assessmentType = a.type;
      // We would need to reconstruct checklist state from scores, which is complex.
      // For simplicity, we'll only pre-fill the text fields and let the coach adjust.
      // You can later enhance by mapping scores back to checkboxes.
      // For now, we'll just pre-fill the text fields.
      _strengthsController.text = a.strengths.join('\n');
      _weaknessesController.text = a.weaknesses.join('\n');
      _recommendationsController.text = a.recommendations.join('\n');
    }
  }

  double _computeCategoryScore(Map<String, bool> items) {
    int total = items.length;
    int checked = items.values.where((v) => v).length;
    return total > 0 ? (checked / total * 100) : 0;
  }

  double _calculateProgress() {
    int totalItems = _financeItems.length +
        _marketingItems.length +
        _hrItems.length +
        _operationsItems.length +
        _governanceItems.length;
    int completedItems = 0;

    for (var v in _financeItems.values) if (v) completedItems++;
    for (var v in _marketingItems.values) if (v) completedItems++;
    for (var v in _hrItems.values) if (v) completedItems++;
    for (var v in _operationsItems.values) if (v) completedItems++;
    for (var v in _governanceItems.values) if (v) completedItems++;

    return completedItems / totalItems;
  }

  Map<String, double> _buildScores() {
    return {
      'finance': _computeCategoryScore(_financeItems),
      'marketing': _computeCategoryScore(_marketingItems),
      'hr': _computeCategoryScore(_hrItems),
      'operations': _computeCategoryScore(_operationsItems),
      'governance': _computeCategoryScore(_governanceItems),
    };
  }

  List<String> _buildPriorities() {
    List<String> priorities = [];
    _challenges.forEach((key, value) {
      if (value) priorities.add(key);
    });
    if (_challengeOther != null && _challengeOther!.isNotEmpty) {
      priorities.add(_challengeOther!);
    }
    return priorities;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Diagnosis' : 'Baseline Diagnosis'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Container(
              color: AppTheme.backgroundColor,
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Enterprise: ${widget.enterpriseName}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Diagnosis Progress',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    '${(_calculateProgress() * 100).toStringAsFixed(0)}%',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.getScoreColor(
                                          _calculateProgress() * 100),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              LinearProgressIndicator(
                                value: _calculateProgress(),
                                backgroundColor: Colors.grey.shade200,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  AppColors.getScoreColor(
                                      _calculateProgress() * 100),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Stepper(
                        type: StepperType.vertical,
                        currentStep: _currentStep,
                        onStepContinue: () {
                          if (_currentStep < 6) {
                            setState(() => _currentStep++);
                          }
                        },
                        onStepCancel: () {
                          if (_currentStep > 0) {
                            setState(() => _currentStep--);
                          }
                        },
                        onStepTapped: (step) =>
                            setState(() => _currentStep = step),
                        steps: [
                          Step(
                            title: const Text('Assessment Info'),
                            isActive: true,
                            state: _currentStep > 0
                                ? StepState.complete
                                : StepState.indexed,
                            content: _buildAssessmentInfoStep(),
                          ),
                          Step(
                            title: const Text('Finance'),
                            isActive: true,
                            state: _currentStep > 1
                                ? StepState.complete
                                : StepState.indexed,
                            content: _buildChecklistSection(
                              'Finance',
                              Icons.attach_money,
                              _financeItems,
                              (value) => _financeOther = value,
                            ),
                          ),
                          Step(
                            title: const Text('Marketing'),
                            isActive: true,
                            state: _currentStep > 2
                                ? StepState.complete
                                : StepState.indexed,
                            content: _buildChecklistSection(
                              'Marketing',
                              Icons.campaign,
                              _marketingItems,
                              (value) => _marketingOther = value,
                            ),
                          ),
                          Step(
                            title: const Text('HR'),
                            isActive: true,
                            state: _currentStep > 3
                                ? StepState.complete
                                : StepState.indexed,
                            content: _buildChecklistSection(
                              'HR',
                              Icons.people,
                              _hrItems,
                              (value) => _hrOther = value,
                            ),
                          ),
                          Step(
                            title: const Text('Operations'),
                            isActive: true,
                            state: _currentStep > 4
                                ? StepState.complete
                                : StepState.indexed,
                            content: _buildChecklistSection(
                              'Operations',
                              Icons.settings,
                              _operationsItems,
                              (value) => _operationsOther = value,
                            ),
                          ),
                          Step(
                            title: const Text('Governance'),
                            isActive: true,
                            state: _currentStep > 5
                                ? StepState.complete
                                : StepState.indexed,
                            content: _buildChecklistSection(
                              'Governance',
                              Icons.account_balance,
                              _governanceItems,
                              (value) => _governanceOther = value,
                            ),
                          ),
                          Step(
                            title: const Text('Final Review'),
                            isActive: true,
                            state: _currentStep > 6
                                ? StepState.complete
                                : StepState.indexed,
                            content: _buildFinalReview(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildAssessmentInfoStep() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Assessment Information',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            TextFormField(
              initialValue: widget.enterpriseName,
              decoration: const InputDecoration(
                labelText: 'Enterprise',
                prefixIcon: Icon(Icons.business, color: AppTheme.primaryColor),
              ),
              readOnly: true,
              enabled: false,
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _assessmentDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now(),
                );
                if (date != null) setState(() => _assessmentDate = date);
              },
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Assessment Date',
                  prefixIcon:
                      Icon(Icons.calendar_today, color: AppTheme.primaryColor),
                ),
                child: Text(
                  '${_assessmentDate.day}/${_assessmentDate.month}/${_assessmentDate.year}',
                ),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _assessmentType,
              decoration: const InputDecoration(
                labelText: 'Assessment Type',
                prefixIcon: Icon(Icons.category, color: AppTheme.primaryColor),
              ),
              items: _assessmentTypes.map((type) {
                return DropdownMenuItem(value: type, child: Text(type));
              }).toList(),
              onChanged: (value) {
                setState(() => _assessmentType = value!);
              },
              validator: (value) =>
                  value == null ? 'Assessment type is required' : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChecklistSection(
    String title,
    IconData icon,
    Map<String, bool> items,
    Function(String) onOtherChanged,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppTheme.primaryColor),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...items.keys.map((key) {
              return CheckboxListTile(
                title: Text(key),
                value: items[key],
                onChanged: (value) {
                  setState(() => items[key] = value ?? false);
                },
                controlAffinity: ListTileControlAffinity.leading,
              );
            }),
            const SizedBox(height: 8),
            TextFormField(
              decoration: const InputDecoration(
                labelText: 'Other (specify)',
                prefixIcon: Icon(Icons.edit, color: AppTheme.primaryColor),
              ),
              onChanged: onOtherChanged,
            ),
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'Score: ${_computeCategoryScore(items).toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color:
                          AppColors.getScoreColor(_computeCategoryScore(items)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFinalReview() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Strengths',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _strengthsController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'List strengths...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Weaknesses',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _weaknessesController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'List weaknesses...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Recommendations',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _recommendationsController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'List recommendations...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Priority Challenges',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            ..._challenges.keys.map((key) {
              return CheckboxListTile(
                title: Text(key),
                value: _challenges[key],
                onChanged: (value) {
                  setState(() => _challenges[key] = value ?? false);
                },
                controlAffinity: ListTileControlAffinity.leading,
              );
            }),
            TextFormField(
              controller: _otherChallengeController,
              decoration: const InputDecoration(
                labelText: 'Other Challenge',
                prefixIcon: Icon(Icons.edit, color: AppTheme.primaryColor),
              ),
              onChanged: (value) => _challengeOther = value,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submitForm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.successColor,
                ),
                child:
                    Text(_isEditing ? 'Update Diagnosis' : 'Submit Diagnosis'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      try {
        List<String> strengths = _strengthsController.text
            .split('\n')
            .where((s) => s.trim().isNotEmpty)
            .toList();
        List<String> weaknesses = _weaknessesController.text
            .split('\n')
            .where((s) => s.trim().isNotEmpty)
            .toList();
        List<String> recommendations = _recommendationsController.text
            .split('\n')
            .where((s) => s.trim().isNotEmpty)
            .toList();

        List<String> priorities = _buildPriorities();
        Map<String, double> scores = _buildScores();

        if (_isEditing) {
          // Update existing assessment
          await _assessmentService
              .updateAssessment(widget.existingAssessment!.id, {
            'date': Timestamp.fromDate(_assessmentDate),
            'type': _assessmentType,
            'scores': scores,
            'strengths': strengths,
            'weaknesses': weaknesses,
            'recommendations': recommendations,
            'updatedAt': Timestamp.now(),
          });
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(Icons.check_circle, color: Colors.white),
                    const SizedBox(width: 12),
                    Expanded(child: Text('Diagnosis updated successfully!')),
                  ],
                ),
                backgroundColor: AppTheme.successColor,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        } else {
          final assessment = Assessment(
            id: '',
            enterpriseId: widget.enterpriseId,
            enterpriseName: widget.enterpriseName,
            coachId: widget.coachId,
            coachName: widget.coachName,
            date: _assessmentDate,
            type: _assessmentType,
            scores: scores,
            strengths: strengths,
            weaknesses: weaknesses,
            recommendations: recommendations,
            status: 'Completed',
          );
          await _assessmentService.addAssessment(assessment);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(Icons.check_circle, color: Colors.white),
                    const SizedBox(width: 12),
                    Expanded(child: Text('Diagnosis submitted successfully!')),
                  ],
                ),
                backgroundColor: AppTheme.successColor,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        }
        if (mounted) Navigator.pop(context);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: $e'),
              backgroundColor: AppTheme.errorColor,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _strengthsController.dispose();
    _weaknessesController.dispose();
    _recommendationsController.dispose();
    _otherChallengeController.dispose();
    super.dispose();
  }
}
