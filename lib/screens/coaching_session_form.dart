import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/session_service.dart';
import '../services/enterprise_service.dart';
import '../models/session.dart';
import '../models/enterprise.dart';
import '../theme/app_theme2.dart';
import '../utils/file_picker_helper.dart';

class CoachingSessionForm extends StatefulWidget {
  final String coachId;
  final String coachName;
  final Enterprise? preSelectedEnterprise;
  final CoachingSession? existingSession;

  const CoachingSessionForm({
    super.key,
    required this.coachId,
    required this.coachName,
    this.preSelectedEnterprise,
    this.existingSession,
  });

  @override
  State<CoachingSessionForm> createState() => _CoachingSessionFormState();
}

class _CoachingSessionFormState extends State<CoachingSessionForm> {
  final _formKey = GlobalKey<FormState>();
  final _sessionService = SessionService();
  final _enterpriseService = EnterpriseService();
  bool _isLoading = false;
  bool _isCompleted = false;
  bool _isEditing = false;

  late final CloudinaryPublic _cloudinary;

  Enterprise? _selectedEnterprise;
  final List<Enterprise> _enterprises = [];

  final _notesController = TextEditingController();

  DateTime? _sessionDate;
  DateTime? _nextVisitDate;
  String? _visitType;
  String? _salesTrend;
  String? _loanStatus;

  final List<String> _visitTypes = ['Physical', 'Phone', 'Online'];
  final List<String> _salesTrends = ['Increase', 'Decrease', 'Same'];
  final List<String> _loanStatuses = ['On Track', 'Delayed', 'Completed'];

  final List<Map<String, dynamic>> _actionItems = [];
  final List<File> _newEvidenceFiles = [];
  List<String> _existingEvidenceUrls = [];

  @override
  void initState() {
    super.initState();
    _cloudinary = CloudinaryPublic('ddpfv3sut', 'sessions', cache: false);
    _loadEnterprises();

    if (widget.existingSession != null) {
      _isEditing = true;
      _populateFormWithExistingSession();
    } else if (widget.preSelectedEnterprise != null) {
      _selectedEnterprise = widget.preSelectedEnterprise;
    }

    _addActionItem();
  }

  Future<void> _loadEnterprises() async {
    final enterprises =
        await _enterpriseService.getEnterprisesForCoach(widget.coachId).first;
    setState(() {
      _enterprises.clear();
      _enterprises.addAll(enterprises);
    });
  }

  void _populateFormWithExistingSession() {
    final session = widget.existingSession!;
    _selectedEnterprise = Enterprise(
      id: session.enterpriseId,
      coachId: session.coachId,
      businessName: session.enterpriseName,
      ownerName: '',
      sector: '',
      location: '',
      phone: '',
      status: '',
      registrationDate: DateTime.now(),
      scores: {},
      priorities: [],
      imageUrl: null,
    );

    _sessionDate = session.scheduledDate;
    _visitType = session.type;
    _notesController.text = session.notes;
    _isCompleted = session.actualDate != null;
    _nextVisitDate = session.nextSessionDate;

    _actionItems.clear();
    if (session.actionItems.isNotEmpty) {
      for (var item in session.actionItems) {
        _actionItems.add({
          'description': item['description'],
          'dueDate': item['dueDate'], // already DateTime
          'completed': item['completed'],
        });
      }
    } else {
      _addActionItem();
    }

    _existingEvidenceUrls = List.from(session.evidenceUrls);
  }

  void _addActionItem() {
    setState(() {
      _actionItems.add({
        'description': '',
        'dueDate': null,
        'completed': false,
      });
    });
  }

  void _removeActionItem(int index) {
    setState(() {
      _actionItems.removeAt(index);
    });
  }

  Future<void> _pickEvidence() async {
    if (_isEditing) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Editing evidence not supported. Create a new session to add more files.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    final picker = ImagePicker();
    final List<XFile> images = await picker.pickMultiImage();
    if (images.isNotEmpty) {
      setState(() {
        _newEvidenceFiles.addAll(images.map((x) => File(x.path)));
      });
    } else {
      final result = await FilePickerHelper.pickFile(
        allowedExtensions: ['pdf', 'doc', 'docx'],
      );
      if (result != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  'Document picking not fully implemented in this example')),
        );
      }
    }
  }

  void _removeNewEvidence(int index) {
    setState(() {
      _newEvidenceFiles.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Session' : 'Coaching Session'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Container(
              color: AppTheme.backgroundColor,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Session Details',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 20),
                              if (_selectedEnterprise == null && !_isEditing)
                                DropdownButtonFormField<Enterprise>(
                                  value: null,
                                  hint: const Text('Select Enterprise'),
                                  decoration: const InputDecoration(
                                    labelText: 'Enterprise',
                                    prefixIcon: Icon(Icons.business,
                                        color: AppTheme.primaryColor),
                                  ),
                                  items: _enterprises.map((e) {
                                    return DropdownMenuItem(
                                      value: e,
                                      child: Text(e.businessName),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    setState(() => _selectedEnterprise = value);
                                  },
                                  validator: (value) => value == null
                                      ? 'Please select an enterprise'
                                      : null,
                                )
                              else
                                TextFormField(
                                  initialValue:
                                      _selectedEnterprise?.businessName ?? '',
                                  decoration: const InputDecoration(
                                    labelText: 'Enterprise',
                                    prefixIcon: Icon(Icons.business,
                                        color: AppTheme.primaryColor),
                                  ),
                                  readOnly: true,
                                  enabled: false,
                                ),
                              const SizedBox(height: 16),
                              InkWell(
                                onTap: () async {
                                  final date = await showDatePicker(
                                    context: context,
                                    initialDate: _sessionDate ?? DateTime.now(),
                                    firstDate: DateTime(2020),
                                    lastDate: DateTime.now()
                                        .add(const Duration(days: 365)),
                                  );
                                  if (date != null) {
                                    setState(() => _sessionDate = date);
                                  }
                                },
                                child: InputDecorator(
                                  decoration: const InputDecoration(
                                    labelText: 'Session Date',
                                    prefixIcon: Icon(Icons.calendar_today,
                                        color: AppTheme.primaryColor),
                                  ),
                                  child: Text(
                                    _sessionDate != null
                                        ? '${_sessionDate!.day}/${_sessionDate!.month}/${_sessionDate!.year}'
                                        : 'Select session date',
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              DropdownButtonFormField<String>(
                                value: _visitType,
                                decoration: const InputDecoration(
                                  labelText: 'Visit Type',
                                  prefixIcon: Icon(Icons.tour,
                                      color: AppTheme.primaryColor),
                                ),
                                items: _visitTypes.map((type) {
                                  return DropdownMenuItem(
                                      value: type, child: Text(type));
                                }).toList(),
                                onChanged: (value) =>
                                    setState(() => _visitType = value),
                                validator: (value) => value == null
                                    ? 'Visit type is required'
                                    : null,
                              ),
                              const SizedBox(height: 16),
                              CheckboxListTile(
                                title: const Text('Session completed?'),
                                value: _isCompleted,
                                onChanged: _sessionDate == null
                                    ? null
                                    : (value) {
                                        setState(() {
                                          _isCompleted = value ?? false;
                                        });
                                      },
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _notesController,
                                maxLines: 6,
                                decoration: const InputDecoration(
                                  labelText: 'Session Notes',
                                  prefixIcon: Icon(Icons.note,
                                      color: AppTheme.primaryColor),
                                  hintText:
                                      'Describe what was discussed, progress made, etc.',
                                  alignLabelWithHint: true,
                                ),
                                validator: (value) =>
                                    value == null || value.isEmpty
                                        ? 'Notes are required'
                                        : null,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Business Indicators (Optional)',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 16),
                              DropdownButtonFormField<String>(
                                value: _salesTrend,
                                decoration: const InputDecoration(
                                  labelText: 'Sales Trend',
                                  prefixIcon: Icon(Icons.show_chart,
                                      color: AppTheme.primaryColor),
                                ),
                                items: _salesTrends.map((trend) {
                                  return DropdownMenuItem(
                                      value: trend, child: Text(trend));
                                }).toList(),
                                onChanged: (value) =>
                                    setState(() => _salesTrend = value),
                              ),
                              const SizedBox(height: 16),
                              DropdownButtonFormField<String>(
                                value: _loanStatus,
                                decoration: const InputDecoration(
                                  labelText: 'Loan Status',
                                  prefixIcon: Icon(Icons.account_balance,
                                      color: AppTheme.primaryColor),
                                ),
                                items: _loanStatuses.map((status) {
                                  return DropdownMenuItem(
                                      value: status, child: Text(status));
                                }).toList(),
                                onChanged: (value) =>
                                    setState(() => _loanStatus = value),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Action Items',
                                    style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600),
                                  ),
                                  if (!_isEditing)
                                    IconButton(
                                      icon: const Icon(Icons.add_circle),
                                      onPressed: _addActionItem,
                                      color: AppTheme.primaryColor,
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Add tasks for the enterprise to complete before the next session.',
                                style:
                                    TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                              const SizedBox(height: 16),
                              ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _actionItems.length,
                                itemBuilder: (context, index) {
                                  return _buildActionItemRow(index);
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Evidence',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Upload photos or documents from the session.',
                                style:
                                    TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                              const SizedBox(height: 16),
                              if (_isEditing &&
                                  _existingEvidenceUrls.isNotEmpty)
                                Column(
                                  children: _existingEvidenceUrls.map((url) {
                                    return ListTile(
                                      leading:
                                          const Icon(Icons.insert_drive_file),
                                      title: Text(url.split('/').last),
                                      trailing:
                                          const Icon(Icons.lock, size: 16),
                                    );
                                  }).toList(),
                                ),
                              if (_newEvidenceFiles.isNotEmpty)
                                Column(
                                  children: _newEvidenceFiles
                                      .asMap()
                                      .entries
                                      .map((entry) {
                                    int idx = entry.key;
                                    File file = entry.value;
                                    return ListTile(
                                      leading:
                                          const Icon(Icons.insert_drive_file),
                                      title: Text(file.path.split('/').last),
                                      trailing: IconButton(
                                        icon: const Icon(Icons.close,
                                            color: Colors.red),
                                        onPressed: () =>
                                            _removeNewEvidence(idx),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              if (!_isEditing)
                                ElevatedButton.icon(
                                  onPressed: _pickEvidence,
                                  icon: const Icon(Icons.upload_file),
                                  label: const Text('Add Photos/Documents'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.secondaryColor,
                                    minimumSize:
                                        const Size(double.infinity, 50),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Next Session',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 16),
                              InkWell(
                                onTap: () async {
                                  final date = await showDatePicker(
                                    context: context,
                                    initialDate: _nextVisitDate ??
                                        DateTime.now()
                                            .add(const Duration(days: 30)),
                                    firstDate: DateTime.now(),
                                    lastDate: DateTime.now()
                                        .add(const Duration(days: 365)),
                                  );
                                  if (date != null) {
                                    setState(() => _nextVisitDate = date);
                                  }
                                },
                                child: InputDecorator(
                                  decoration: const InputDecoration(
                                    labelText: 'Schedule Next Visit',
                                    prefixIcon: Icon(Icons.calendar_month,
                                        color: AppTheme.primaryColor),
                                  ),
                                  child: Text(
                                    _nextVisitDate != null
                                        ? '${_nextVisitDate!.day}/${_nextVisitDate!.month}/${_nextVisitDate!.year}'
                                        : 'Select next visit date',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _submitForm,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.successColor,
                            minimumSize: const Size(double.infinity, 50),
                          ),
                          child: Text(_isEditing
                              ? 'Update Session'
                              : 'Schedule Session'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildActionItemRow(int index) {
    final item = _actionItems[index];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: TextFormField(
              initialValue: item['description'],
              decoration: const InputDecoration(
                labelText: 'Task description',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                item['description'] = value;
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: InkWell(
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: item['dueDate'] ??
                      DateTime.now().add(const Duration(days: 7)),
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (date != null) {
                  setState(() {
                    item['dueDate'] = date;
                  });
                }
              },
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Due date',
                  border: OutlineInputBorder(),
                ),
                child: Text(
                  item['dueDate'] != null
                      ? '${item['dueDate'].day}/${item['dueDate'].month}/${item['dueDate'].year}'
                      : 'Select',
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.remove_circle, color: Colors.red),
            onPressed: () => _removeActionItem(index),
          ),
        ],
      ),
    );
  }

  Future<void> _submitForm() async {
    if (_selectedEnterprise == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an enterprise')),
      );
      return;
    }

    if (_isCompleted &&
        _sessionDate != null &&
        _sessionDate!.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot mark a future session as completed.'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      try {
        List<String> evidenceUrls = [];

        if (!_isEditing) {
          for (var file in _newEvidenceFiles) {
            try {
              final response = await _cloudinary.uploadFile(
                CloudinaryFile.fromFile(
                  file.path,
                  folder: 'sessions/${_selectedEnterprise!.id}',
                ),
              );
              evidenceUrls.add(response.secureUrl);
            } catch (e) {
              print('Upload error: $e');
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content:
                      Text('Failed to upload ${file.path.split('/').last}'),
                  backgroundColor: Colors.orange,
                ),
              );
            }
          }
        } else {
          evidenceUrls = _existingEvidenceUrls;
        }

        // Prepare action items with raw DateTime values (for creating a new session object)
        List<Map<String, dynamic>> actionItemsRaw = _actionItems
            .where((item) => item['description'].trim().isNotEmpty)
            .map((item) {
          return {
            'description': item['description'],
            'dueDate': item['dueDate'], // This is a DateTime? (or null)
            'completed': item['completed'] ?? false,
          };
        }).toList();

        // Prepare action items with Timestamp values (for updates map)
        List<Map<String, dynamic>> actionItemsWithTimestamp = _actionItems
            .where((item) => item['description'].trim().isNotEmpty)
            .map((item) {
          return {
            'description': item['description'],
            'dueDate': item['dueDate'] != null
                ? Timestamp.fromDate(item['dueDate'])
                : null,
            'completed': item['completed'] ?? false,
          };
        }).toList();

        String notes = _notesController.text;
        if (_salesTrend != null || _loanStatus != null) {
          notes += '\n\n--- Business Indicators ---\n';
          if (_salesTrend != null) notes += 'Sales Trend: $_salesTrend\n';
          if (_loanStatus != null) notes += 'Loan Status: $_loanStatus\n';
        }

        if (_isEditing) {
          final sessionId = widget.existingSession!.id;
          final updates = {
            'scheduledDate': Timestamp.fromDate(_sessionDate ?? DateTime.now()),
            'actualDate': _isCompleted
                ? Timestamp.fromDate(_sessionDate ?? DateTime.now())
                : null,
            'type': _visitType ?? 'Regular',
            'notes': notes,
            'actionItems':
                actionItemsWithTimestamp, // use Timestamp for Firestore update
            'evidenceUrls': evidenceUrls,
            'photoCount': evidenceUrls.length,
            'followUpRequired': _nextVisitDate != null,
            'nextSessionDate': _nextVisitDate != null
                ? Timestamp.fromDate(_nextVisitDate!)
                : null,
            'updatedAt': Timestamp.now(),
          };
          await _sessionService.updateSession(sessionId, updates);

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.white),
                    SizedBox(width: 12),
                    Expanded(child: Text('Session updated successfully!')),
                  ],
                ),
                backgroundColor: AppTheme.successColor,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        } else {
          final session = CoachingSession(
            id: '',
            enterpriseId: _selectedEnterprise!.id,
            enterpriseName: _selectedEnterprise!.businessName,
            coachId: widget.coachId,
            coachName: widget.coachName,
            scheduledDate: _sessionDate ?? DateTime.now(),
            actualDate: _isCompleted ? _sessionDate : null,
            type: _visitType ?? 'Regular',
            notes: notes,
            actionItems: actionItemsRaw, // use raw DateTime for model
            evidenceUrls: evidenceUrls,
            photoCount: evidenceUrls.length,
            followUpRequired: _nextVisitDate != null,
            nextSessionDate: _nextVisitDate,
          );
          await _sessionService.addSession(session);

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.white),
                    SizedBox(width: 12),
                    Expanded(child: Text('Session scheduled successfully!')),
                  ],
                ),
                backgroundColor: AppTheme.successColor,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        }

        if (mounted) {
          Navigator.pop(context);
        }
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
    _notesController.dispose();
    super.dispose();
  }
}
