import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'core/theme/app_theme.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MedVaultApp());
}


class MedVaultApp extends StatelessWidget {
  const MedVaultApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MedVault AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const MainNavigation(),
    );
  }
}

class MV {
  static const teal = Color(0xFF10988B);
  static const dark = Color(0xFF173E3B);
  static const background = Color(0xFFF7FBFA);
  static const pale = Color(0xFFEFFBF8);
  static const border = Color(0xFFE8EBF0);
  static const muted = Color(0xFF71817F);
  static const white = Colors.white;
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int selectedIndex = 0;

  final pages = const [
    HomeScreen(),
    ReportsScreen(),
    UploadScreen(),
    ShareScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MV.background,
      body: SafeArea(
        child: IndexedStack(
          index: selectedIndex,
          children: pages,
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: MV.border)),
        ),
        child: NavigationBar(
          height: 70,
          selectedIndex: selectedIndex,
          backgroundColor: Colors.white,
          indicatorColor: MV.pale,
          onDestinationSelected: (index) {
            setState(() => selectedIndex = index);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home, color: MV.teal),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.folder_outlined),
              selectedIcon: Icon(Icons.folder, color: MV.teal),
              label: 'Reports',
            ),
            NavigationDestination(
              icon: Icon(Icons.add_circle, color: MV.teal, size: 32),
              selectedIcon: Icon(Icons.add_circle, color: MV.teal, size: 34),
              label: 'Upload',
            ),
            NavigationDestination(
              icon: Icon(Icons.share_outlined),
              selectedIcon: Icon(Icons.share, color: MV.teal),
              label: 'Share',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person, color: MV.teal),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================
// HOME DASHBOARD
// =====================================================

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MV.background,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 25),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Assalam-o-Alaikum, Maira',
                        style: TextStyle(
                          color: MV.dark,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Tuesday, 1 December',
                        style: TextStyle(color: MV.muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                CircleAvatar(
                  backgroundColor: MV.pale,
                  child: Icon(Icons.person, color: MV.teal),
                ),
              ],
            ),

            const SizedBox(height: 22),

            Row(
              children: [
                const Text(
                  'Viewing records:',
                  style: TextStyle(color: MV.muted, fontSize: 12),
                ),
                const SizedBox(width: 8),
                _profileChip('Me', true),
                const SizedBox(width: 7),
                _addChip(context),
              ],
            ),

            const SizedBox(height: 22),

            const SectionTitle('Health Overview'),
            const SizedBox(height: 12),

            Row(
              children: const [
                Expanded(
                  child: MetricCard(
                    title: 'Reports Parsed',
                    value: '0',
                    icon: Icons.description_outlined,
                  ),
                ),
                SizedBox(width: 9),
                Expanded(
                  child: MetricCard(
                    title: 'Normal This Month',
                    value: '0',
                    icon: Icons.check_circle_outline,
                  ),
                ),
                SizedBox(width: 9),
                Expanded(
                  child: MetricCard(
                    title: 'Need Attention',
                    value: '0',
                    icon: Icons.warning_amber_outlined,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 22),

            Row(
              children: [
                Expanded(
                  child: ActionCard(
                    icon: Icons.upload_file,
                    title: 'Upload a report',
                    subtitle: 'Scan or select a file',
                    onTap: () => _goToTab(context, 2),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ActionCard(
                    icon: Icons.medication_outlined,
                    title: 'Add medications',
                    subtitle: 'Track your medicines',
                    onTap: () => _openFeature(
                      context,
                      'Medication Management',
                      'Organize medicines and schedules.',
                      Icons.medication,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 23),

            const SectionTitle('Your Health Tools'),
            const SizedBox(height: 12),

            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 2.05,
              children: [
                FeatureTile(
                  icon: Icons.medication_outlined,
                  title: 'Medication',
                  onTap: () => _openFeature(
                    context, 'Medication', 'Manage your medicines.',
                    Icons.medication,
                  ),
                ),
                FeatureTile(
                  icon: Icons.show_chart,
                  title: 'Trends',
                  onTap: () => _openFeature(
                    context, 'Health Trends', 'Track your health history.',
                    Icons.show_chart,
                  ),
                ),
                FeatureTile(
                  icon: Icons.lightbulb_outline,
                  title: 'Insights',
                  onTap: () => _openFeature(
                    context, 'AI Insights', 'Understand your health data.',
                    Icons.lightbulb_outline,
                  ),
                ),
                FeatureTile(
                  icon: Icons.auto_awesome,
                  title: 'Ask AI',
                  onTap: () => _openFeature(
                    context, 'AI Assistant', 'Ask general health questions.',
                    Icons.auto_awesome,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 23),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SectionTitle('My Vault'),
                TextButton(
                  onPressed: () => _goToTab(context, 1),
                  child: const Text('0  ›'),
                ),
              ],
            ),

            const MenuCard(
              icon: Icons.folder_open_outlined,
              title: 'My Medical Records',
              subtitle: 'Your reports and health documents',
            ),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SectionTitle('Prescriptions'),
                TextButton(
                  onPressed: () => _goToTab(context, 1),
                  child: const Text('View ›'),
                ),
              ],
            ),

            const MenuCard(
              icon: Icons.receipt_long_outlined,
              title: 'My Prescriptions',
              subtitle: 'Your saved prescriptions',
            ),

            const SizedBox(height: 18),

            const SectionTitle('Recent Reports'),
            const SizedBox(height: 12),
            const EmptyState(
              icon: Icons.description_outlined,
              title: 'No reports yet',
              subtitle: 'Your recent medical reports will appear here.',
            ),

            const SizedBox(height: 22),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SectionTitle('Emergency Card'),
                TextButton.icon(
                  onPressed: () => _openFeature(
                    context,
                    'Edit Emergency Card',
                    'Add your emergency medical details.',
                    Icons.emergency,
                  ),
                  icon: const Icon(Icons.add, size: 17),
                  label: const Text('Emergency Card'),
                ),
              ],
            ),

            const EmergencyCard(),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showMessage(
                      context, 'Emergency card download will be connected.',
                    ),
                    icon: const Icon(Icons.download_outlined),
                    label: const Text('Download'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showMessage(
                      context, 'Emergency card sharing will be connected.',
                    ),
                    icon: const Icon(Icons.share_outlined),
                    label: const Text('Share'),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _openFeature(
                  context,
                  'Doctor View',
                  'Offline emergency and medical information.',
                  Icons.medical_information,
                ),
                icon: const Icon(Icons.local_hospital_outlined),
                label: const Text('Show to doctor — Offline'),
                style: FilledButton.styleFrom(
                  backgroundColor: MV.teal,
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _profileChip(String text, bool selected) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
    decoration: BoxDecoration(
      color: selected ? MV.pale : Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: selected ? MV.teal : MV.border,
      ),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: selected ? MV.teal : MV.dark,
        fontWeight: FontWeight.w600,
        fontSize: 12,
      ),
    ),
  );
}

Widget _addChip(BuildContext context) {
  return InkWell(
    onTap: () => _openFeature(
      context, 'Family Profiles', 'Add a family member.', Icons.group,
    ),
    borderRadius: BorderRadius.circular(20),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MV.border),
      ),
      child: const Row(
        children: [
          Icon(Icons.add, size: 15, color: MV.teal),
          Text(' Add', style: TextStyle(color: MV.teal, fontSize: 12)),
        ],
      ),
    ),
  );
}

// =====================================================
// REPORTS
// =====================================================

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String selectedFilter = 'All';
  final searchController = TextEditingController();

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filters = ['All', 'Lab Reports', 'Prescriptions', 'Attention'];

    return Scaffold(
      backgroundColor: MV.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(19),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ScreenHeader(
                title: 'My Reports',
                subtitle: 'Your medical documents, organized.',
              ),
              const SizedBox(height: 22),

              TextField(
                controller: searchController,
                decoration: InputDecoration(
                  hintText: 'Search by lab or test name...',
                  prefixIcon: const Icon(Icons.search, color: MV.teal),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: const BorderSide(color: MV.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: const BorderSide(color: MV.border),
                  ),
                ),
              ),

              const SizedBox(height: 17),

              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: filters.map((filter) {
                    final selected = selectedFilter == filter;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(filter),
                        selected: selected,
                        selectedColor: MV.pale,
                        onSelected: (_) {
                          setState(() => selectedFilter = filter);
                        },
                        labelStyle: TextStyle(
                          color: selected ? MV.teal : MV.dark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 25),
              const SectionTitle('Lab Reports'),
              const SizedBox(height: 12),

              EmptyState(
                icon: Icons.folder_open_outlined,
                title: 'No reports yet',
                subtitle:
                'Upload your first lab report to see it here.',
                action: FilledButton.icon(
                  onPressed: () => _goToTab(context, 2),
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Upload your first report'),
                  style: FilledButton.styleFrom(
                    backgroundColor: MV.teal,
                  ),
                ),
              ),

              const SizedBox(height: 25),
              const SectionTitle('Prescriptions'),
              const SizedBox(height: 12),
              const EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No prescriptions yet',
                subtitle: 'Your saved prescriptions will appear here.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =====================================================
// UPLOAD
// =====================================================

class UploadScreen extends StatelessWidget {
  const UploadScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MV.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ScreenHeader(
                title: 'Upload Report',
                subtitle: 'Add a new document to your medical vault.',
              ),
              const SizedBox(height: 25),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: MV.border),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.cloud_upload_outlined,
                      color: MV.teal,
                      size: 55,
                    ),
                    SizedBox(height: 15),
                    Text(
                      'Add your medical document',
                      style: TextStyle(
                        color: MV.dark,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Choose a PDF or image of your medical report or prescription.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: MV.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _uploadButton(
                context,
                Icons.camera_alt_outlined,
                'Scan with Camera',
              ),
              const SizedBox(height: 12),
              _uploadButton(
                context,
                Icons.photo_library_outlined,
                'Choose from Gallery',
              ),
              const SizedBox(height: 12),
              _uploadButton(
                context,
                Icons.picture_as_pdf_outlined,
                'Select PDF Document',
              ),
              const Spacer(),
              const Text(
                'Your medical documents should only be shared with services you trust. AI explanations are informational, not a diagnosis.',
                style: TextStyle(color: MV.muted, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _uploadButton(
    BuildContext context,
    IconData icon,
    String label,
    ) {
  return SizedBox(
    width: double.infinity,
    child: OutlinedButton.icon(
      onPressed: () => _showMessage(
        context,
        '$label will be connected in the upload implementation.',
      ),
      icon: Icon(icon, color: MV.teal),
      label: Text(label, style: const TextStyle(color: MV.dark)),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(55),
        side: const BorderSide(color: MV.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    ),
  );
}

// =====================================================
// SHARE
// =====================================================

class ShareScreen extends StatefulWidget {
  const ShareScreen({super.key});

  @override
  State<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends State<ShareScreen> {
  String shareTarget = 'My records';
  String shareAmount = 'All records';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MV.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(19),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ScreenHeader(
                title: 'Share Records',
                subtitle: 'Share your health information securely.',
              ),
              const SizedBox(height: 22),

              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: MV.pale,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: MV.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.phone_android,
                        color: MV.teal, size: 35),
                    const SizedBox(height: 12),
                    const Text(
                      'Show on this phone',
                      style: TextStyle(
                        color: MV.dark,
                        fontWeight: FontWeight.bold,
                        fontSize: 19,
                      ),
                    ),
                    const SizedBox(height: 7),
                    const Text(
                      'No internet needed — hand your phone to the doctor.',
                      style: TextStyle(color: MV.muted),
                    ),
                    const SizedBox(height: 15),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => _openFeature(
                          context,
                          'Offline Doctor View',
                          'Your stored medical information for clinic visits.',
                          Icons.medical_information,
                        ),
                        icon: const Icon(Icons.visibility_outlined),
                        label: const Text('Show Medical Records'),
                        style: FilledButton.styleFrom(
                          backgroundColor: MV.teal,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),
              const SectionTitle('Create Share Link'),
              const SizedBox(height: 14),

              const Text(
                'What to share',
                style: TextStyle(
                  color: MV.dark,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 9),

              DropdownButtonFormField<String>(
                value: shareTarget,
                decoration: _inputDecoration(),
                items: ['My records', 'Family member']
                    .map((v) => DropdownMenuItem(
                  value: v,
                  child: Text(v),
                ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => shareTarget = v);
                },
              ),

              const SizedBox(height: 17),
              const Text(
                'How much to share',
                style: TextStyle(
                  color: MV.dark,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 9),

              DropdownButtonFormField<String>(
                initialValue: shareAmount,
                decoration: _inputDecoration(),
                items: ['All records', 'Select reports']
                    .map(
                      (v) => DropdownMenuItem<String>(
                    value: v,
                    child: Text(v),
                  ),
                )
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    setState(() {
                      shareAmount = v;
                    });
                  }
                },
              ),

              const SizedBox(height: 17),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _showMessage(
                    context,
                    'Secure link generation will be connected to Firebase.',
                  ),
                  icon: const Icon(Icons.link),
                  label: const Text('Generate Share Link'),
                  style: FilledButton.styleFrom(
                    backgroundColor: MV.teal,
                    minimumSize: const Size.fromHeight(52),
                  ),
                ),
              ),

              const SizedBox(height: 28),
              const SectionTitle('Active Links'),
              const SizedBox(height: 12),
              const EmptyState(
                icon: Icons.link_off,
                title: 'No active links',
                subtitle: 'Your generated share links will appear here.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

InputDecoration _inputDecoration() {
  return InputDecoration(
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: MV.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: MV.border),
    ),
  );
}

// =====================================================
// PROFILE
// =====================================================

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MV.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(19),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ScreenHeader(
                title: 'My Profile',
                subtitle: 'Manage your personal and medical information.',
              ),
              const SizedBox(height: 22),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: MV.border),
                ),
                child: const Column(
                  children: [
                    CircleAvatar(
                      radius: 38,
                      backgroundColor: MV.pale,
                      child: Icon(
                        Icons.person,
                        color: MV.teal,
                        size: 40,
                      ),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Maira Masood',
                      style: TextStyle(
                        color: MV.dark,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                    Text(
                      'City: Not set',
                      style: TextStyle(color: MV.muted),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),
              const SectionTitle('Medical Information'),
              const SizedBox(height: 12),

              const MenuCard(
                icon: Icons.warning_amber_outlined,
                title: 'Allergies',
                subtitle: 'None added',
              ),
              const MenuCard(
                icon: Icons.medical_information_outlined,
                title: 'Chronic Conditions',
                subtitle: 'None added',
              ),
              MenuCard(
                icon: Icons.contact_phone_outlined,
                title: 'Emergency Contact',
                subtitle: 'Not set',
                trailing: TextButton(
                  onPressed: () => _openFeature(
                    context,
                    'Emergency Contact',
                    'Add an emergency contact.',
                    Icons.contact_phone,
                  ),
                  child: const Text('Add'),
                ),
              ),

              const SizedBox(height: 23),
              const SectionTitle('Family Members'),
              const SizedBox(height: 12),

              MenuCard(
                icon: Icons.family_restroom,
                title: 'Manage Family',
                subtitle: 'Invite family members to track their health.',
                trailing: TextButton(
                  onPressed: () => _openFeature(
                    context,
                    'Invite Family',
                    'Add or invite a family member.',
                    Icons.group_add,
                  ),
                  child: const Text('Invite'),
                ),
              ),

              const SizedBox(height: 23),
              const SectionTitle('Refer a Friend'),
              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.all(19),
                decoration: BoxDecoration(
                  color: MV.pale,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: MV.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.card_giftcard,
                        color: MV.teal, size: 30),
                    const SizedBox(height: 10),
                    const Text(
                      'Invite friends to MedVault AI',
                      style: TextStyle(
                        color: MV.dark,
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 7),
                    const Text(
                      'Earn 7 days of premium access when an invited friend uploads a report.',
                      style: TextStyle(color: MV.muted),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Your referral code',
                      style: TextStyle(color: MV.muted, fontSize: 12),
                    ),
                    const SizedBox(height: 5),
                    const SelectableText(
                      'MV4DB899D0',
                      style: TextStyle(
                        color: MV.teal,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.3,
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => _showMessage(
                        context, 'Referral sharing will be connected.',
                      ),
                      icon: const Icon(Icons.share_outlined),
                      label: const Text('Share Referral Code'),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              const MenuCard(
                icon: Icons.security_outlined,
                title: 'Security & Privacy',
                subtitle: 'Manage your account security.',
              ),
              const MenuCard(
                icon: Icons.settings_outlined,
                title: 'Settings',
                subtitle: 'Manage app preferences.',
              ),
              const SizedBox(height: 15),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _showMessage(
                    context, 'Logout will be connected to authentication.',
                  ),
                  icon: const Icon(Icons.logout, color: Colors.red),
                  label: const Text(
                    'Log Out',
                    style: TextStyle(color: Colors.red),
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

// =====================================================
// REUSABLE UI COMPONENTS
// =====================================================

class ScreenHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const ScreenHeader({
    super.key,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: MV.dark,
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: const TextStyle(color: MV.muted, fontSize: 13),
        ),
      ],
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;

  const SectionTitle(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: MV.dark,
        fontWeight: FontWeight.bold,
        fontSize: 17,
      ),
    );
  }
}

class MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const MetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 112),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: MV.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: MV.teal, size: 22),
          const SizedBox(height: 9),
          Text(
            value,
            style: const TextStyle(
              color: MV.dark,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              color: MV.muted,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const ActionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: MV.pale,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: MV.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: MV.teal, size: 26),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(
                color: MV.dark,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                color: MV.muted,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FeatureTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const FeatureTile({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: MV.border),
        ),
        child: Row(
          children: [
            Icon(icon, color: MV.teal, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: MV.dark,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: MV.muted, size: 18),
          ],
        ),
      ),
    );
  }
}

class MenuCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;

  const MenuCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MV.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: MV.pale,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: MV.teal),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: MV.dark,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: MV.muted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null)
            trailing!
          else
            const Icon(Icons.chevron_right, color: MV.muted),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(23),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MV.border),
      ),
      child: Column(
        children: [
          Icon(icon, color: MV.teal, size: 37),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: MV.dark,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: MV.muted,
              fontSize: 12,
            ),
          ),
          if (action != null) ...[
            const SizedBox(height: 16),
            action!,
          ],
        ],
      ),
    );
  }
}

class EmergencyCard extends StatelessWidget {
  const EmergencyCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MV.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.emergency, color: MV.teal, size: 24),
              SizedBox(width: 9),
              Text(
                'Maira Masood',
                style: TextStyle(
                  color: MV.dark,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          Divider(height: 24),
          EmergencyDetail(label: 'Blood Group', value: 'Not set'),
          EmergencyDetail(label: 'Conditions', value: 'Not added'),
          EmergencyDetail(label: 'Allergies', value: 'Not added'),
          EmergencyDetail(label: 'Emergency Contact', value: 'Not set'),
        ],
      ),
    );
  }
}

class EmergencyDetail extends StatelessWidget {
  final String label;
  final String value;

  const EmergencyDetail({
    super.key,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: MV.muted, fontSize: 12),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: MV.dark,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// NAVIGATION AND HELPERS
// =====================================================

void _goToTab(BuildContext context, int index) {
  final state = context.findAncestorStateOfType<_MainNavigationState>();
  state?.setState(() => state.selectedIndex = index);
}

void _openFeature(
    BuildContext context,
    String title,
    String description,
    IconData icon,
    ) {
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => FeaturePage(
        title: title,
        description: description,
        icon: icon,
      ),
    ),
  );
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}

class FeaturePage extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;

  const FeaturePage({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MV.background,
      appBar: AppBar(
        title: Text(title),
        backgroundColor: MV.background,
        foregroundColor: MV.dark,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 60, color: MV.teal),
              const SizedBox(height: 18),
              Text(
                title,
                style: const TextStyle(
                  color: MV.dark,
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                description,
                textAlign: TextAlign.center,
                style: const TextStyle(color: MV.muted),
              ),
              const SizedBox(height: 20),
              const Text(
                'Detailed functionality will be implemented in this module.',
                textAlign: TextAlign.center,
                style: TextStyle(color: MV.muted, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
