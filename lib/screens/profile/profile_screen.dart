import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sizer/sizer.dart';
import 'package:iconsax/iconsax.dart';
import 'package:tabadulalkheir/screens/chats/chat_screen.dart';

class ProfileScreen extends StatefulWidget {
  final String uid;
  const ProfileScreen({super.key, required this.uid});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  final usersCol = FirebaseFirestore.instance.collection('users');
  final postsCol = FirebaseFirestore.instance.collection('posts');
  final exchangesCol = FirebaseFirestore.instance.collection('exchanges');

  bool isLoading = true;
  Map<String, dynamic>? userData;
  late TabController _tabController;

  File? localImage;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    usersCol.doc(widget.uid).snapshots().listen((s) {
      if (s.exists) {
        setState(() {
          userData = s.data()!;
          isLoading = false;
        });
      }
    });
  }

  Future<void> pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        localImage = File(picked.path);
      });
    }
  }

  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (r) => false);
  }

  Future<void> _deletePost(String postId) async {
    await postsCol.doc(postId).delete();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final name =
        '${userData?['firstName'] ?? ''} ${userData?['secondName'] ?? ''}'
            .trim();
    final email = userData?['email'] ?? '';
    final city = userData?['location']?['city'] ?? 'غير محدد';
    final country = userData?['location']?['country'] ?? '';
    final location = '${country.isNotEmpty ? "$country، " : ""}$city';

    final List<double> ratings =
        (userData?['ratings'] as List?)
            ?.where((e) => e is num)
            .map<double>((e) => (e as num).toDouble())
            .toList() ??
        [];
    final double averageRating = ratings.isEmpty
        ? 0.0
        : ratings.reduce((a, b) => a + b) / ratings.length;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        floatingActionButton: FloatingActionButton(
          onPressed: () => _showEditListDialog(context),
          backgroundColor: theme.primaryColor,
          child: const Icon(Iconsax.add, color: Colors.white),
        ),
        backgroundColor: Colors.grey[100],
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              SliverAppBar(
                backgroundColor: const Color(0xFF5B9F91),
                pinned: true,
                elevation: 2,
                centerTitle: true,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(18),
                  ),
                ),
                title: Text(
                  'الملف الشخصي',
                  style: GoogleFonts.cairo(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                leading: IconButton(
                  onPressed: () => _showEditDialog(context),
                  icon: const Icon(Iconsax.edit, color: Colors.white),
                ),
                bottom: TabBar(
                  controller: _tabController,
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white70,
                  indicatorColor: Colors.white,
                  tabs: const [
                    Tab(text: 'المهارات'),
                    Tab(text: 'منشوراتي'),
                    Tab(text: 'التبادلات'),
                  ],
                ),
              ),
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    SizedBox(height: 3.h),
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        CircleAvatar(
                          radius: 13.w,
                          backgroundImage: localImage != null
                              ? FileImage(localImage!)
                              : null,
                          backgroundColor: Colors.teal[100],
                          child: localImage == null
                              ? const Icon(Icons.person, size: 20)
                              : null,
                        ),
                        Positioned(
                          bottom: 2,
                          right: 2,
                          child: InkWell(
                            onTap: pickImage,
                            child: CircleAvatar(
                              radius: 16,
                              backgroundColor: Colors.white,
                              child: const Icon(Iconsax.camera, size: 18),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 1.5.h),
                    Text(
                      name.isEmpty ? 'مستخدم' : name,
                      style: GoogleFonts.cairo(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    SizedBox(height: 1.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Iconsax.location, color: Colors.teal, size: 18),
                        const SizedBox(width: 4),
                        Text(location, style: GoogleFonts.tajawal(fontSize: 12.sp)),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Iconsax.sms, color: Colors.teal, size: 18),
                        const SizedBox(width: 4),
                        Text(email, style: GoogleFonts.tajawal(fontSize: 12.sp)),
                      ],
                    ),
                    SizedBox(height: 1.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ...List.generate(
                          5,
                          (index) => Icon(
                            index < averageRating.round()
                                ? Iconsax.star1
                                : Iconsax.star,
                            color: Colors.amber,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          ratings.isEmpty
                              ? "0.0"
                              : "${averageRating.toStringAsFixed(1)} (${ratings.length} تقييم)",
                          style: GoogleFonts.tajawal(fontSize: 12.sp),
                        ),
                      ],
                    ),
                    SizedBox(height: 2.h),
                  ],
                ),
              ),
            ];
          },
          body: TabBarView(
            controller: _tabController,
            children: [
              _buildSkillsTab(),
              _buildPostsTab(),
              _buildExchangesTab(),
            ],
          ),
        ),
        bottomNavigationBar: Padding(
          padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red[400],
              padding: EdgeInsets.symmetric(vertical: 1.8.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 2,
            ),
            onPressed: logout,
            icon: const Icon(Iconsax.logout, color: Colors.white),
            label: Text(
              'تسجيل الخروج',
              style: GoogleFonts.cairo(fontSize: 13.sp, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSkillsTab() {
    final skills = List<String>.from(userData?['skills'] ?? []);
    if (skills.isEmpty) {
      return Center(child: Text('لا توجد مهارات', style: GoogleFonts.tajawal(fontSize: 12.sp)));
    }
    return ListView.separated(
      padding: EdgeInsets.all(3.w),
      itemBuilder: (_, i) => Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 2,
        child: ListTile(
          title: Text(skills[i], style: GoogleFonts.cairo(fontSize: 13.sp)),
          trailing: IconButton(
            icon: const Icon(Iconsax.trash, color: Colors.red),
            onPressed: () {
              final updatedList = List.from(userData?['skills'] ?? []);
              updatedList.remove(skills[i]);
              usersCol.doc(widget.uid).update({'skills': updatedList});
            },
          ),
        ),
      ),
      separatorBuilder: (_, __) => SizedBox(height: 1.h),
      itemCount: skills.length,
    );
  }

  Widget _buildPostsTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: postsCol
          .where('userId', isEqualTo: widget.uid)
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return Center(child: CircularProgressIndicator());
        final posts = snapshot.data!.docs;
        if (posts.isEmpty) return Center(child: Text('لا توجد منشورات', style: GoogleFonts.tajawal(fontSize: 12.sp)));

        return ListView.builder(
          padding: EdgeInsets.all(3.w),
          itemCount: posts.length,
          itemBuilder: (context, index) {
            final post = posts[index].data() as Map<String, dynamic>;
            return Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 2,
              child: ListTile(
                title: Text(post['text'] ?? '', style: GoogleFonts.cairo(fontSize: 13.sp)),
                subtitle: Text('نوع: ${post['type']}', style: GoogleFonts.tajawal(fontSize: 11.sp)),
                trailing: IconButton(
                  icon: const Icon(Iconsax.trash, color: Colors.red),
                  onPressed: () => _deletePost(posts[index].id),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildExchangesTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: exchangesCol
          .where('participants', arrayContains: widget.uid)
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return Center(child: CircularProgressIndicator());
        final exchanges = snapshot.data!.docs;
        if (exchanges.isEmpty) return Center(child: Text('لا توجد تبادلات', style: GoogleFonts.tajawal(fontSize: 12.sp)));

        return ListView.builder(
          padding: EdgeInsets.all(3.w),
          itemCount: exchanges.length,
          itemBuilder: (context, index) {
            final exchange = exchanges[index].data() as Map<String, dynamic>;
            final otherUserId = exchange['participants'].firstWhere(
              (id) => id != widget.uid);

            return FutureBuilder<DocumentSnapshot>(
              future: usersCol.doc(otherUserId).get(),
              builder: (context, userSnapshot) {
                if (!userSnapshot.hasData) return ListTile(title: Text('جاري التحميل...'));
                final user = userSnapshot.data!.data() as Map<String, dynamic>;
                final userName = '${user['firstName']} ${user['secondName']}';

                return Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 2,
                  child: ListTile(
                    title: Text(userName, style: GoogleFonts.cairo(fontSize: 13.sp)),
                    subtitle: Text('حالة: ${exchange['status']}', style: GoogleFonts.tajawal(fontSize: 11.sp)),
                    trailing: const Icon(Iconsax.message, color: Color(0xFF5B9F91)),
                    onTap: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => ChatScreen(
                        chatId: exchanges[index].id,
                        title: userName,
                      ),
                    )),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  void _showEditDialog(BuildContext context) {
    final firstNameCtrl = TextEditingController(text: userData?['firstName'] ?? '');
    final secondNameCtrl = TextEditingController(text: userData?['secondName'] ?? '');
    String selectedCountry = userData?['location']?['country'] ?? '';
    String selectedCity = userData?['location']?['city'] ?? '';

    final countries = ['العراق'];
    final citiesMap = {
      'العراق': ['بغداد', 'البصرة', 'نينوى', 'أربيل', 'السليمانية', 'النجف', 'كربلاء', 'ذي قار', 'واسط', 'ديالى', 'كركوك', 'صلاح الدين', 'المثنى', 'القادسية', 'بابل', 'الأنبار', 'دهوك', 'ميسان'],
    };

    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text('تعديل المعلومات'),
          content: SingleChildScrollView(
            child: Column(
              children: [
                TextField(
                  controller: firstNameCtrl,
                  decoration: const InputDecoration(labelText: 'الاسم الأول'),
                ),
                TextField(
                  controller: secondNameCtrl,
                  decoration: const InputDecoration(labelText: 'الاسم الثاني'),
                ),
                DropdownButtonFormField<String>(
                  value: selectedCountry.isNotEmpty ? selectedCountry : null,
                  decoration: const InputDecoration(labelText: 'البلد'),
                  items: countries.map((c) {
                    return DropdownMenuItem(value: c, child: Text(c));
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      selectedCountry = value ?? '';
                      selectedCity = '';
                    });
                  },
                ),
                if (selectedCountry.isNotEmpty)
                  DropdownButtonFormField<String>(
                    value: selectedCity.isNotEmpty ? selectedCity : null,
                    decoration: const InputDecoration(labelText: 'المدينة'),
                    items: (citiesMap[selectedCountry] ?? []).map((city) {
                      return DropdownMenuItem(value: city, child: Text(city));
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        selectedCity = value ?? '';
                      });
                    },
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () {
                usersCol.doc(widget.uid).update({
                  'firstName': firstNameCtrl.text.trim(),
                  'secondName': secondNameCtrl.text.trim(),
                  'location': {
                    'country': selectedCountry,
                    'city': selectedCity,
                  },
                });
                Navigator.pop(context);
              },
              child: const Text('حفظ'),
            ),
          ],
        );
      },
    );
  }

  void _showEditListDialog(BuildContext context) {
    String selectedType = 'skills';
    final ctrl = TextEditingController();

    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text('إضافة بيانات'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: selectedType,
                items: const [
                  DropdownMenuItem(value: 'skills', child: Text('مهارة')),
                ],
                onChanged: (v) {
                  if (v != null) {
                    selectedType = v;
                  }
                },
              ),
              TextField(
                controller: ctrl,
                decoration: const InputDecoration(labelText: 'اسم المهارة'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () {
                final value = ctrl.text.trim();
                if (value.isEmpty) return;

                final updatedList = List.from(userData?[selectedType] ?? []);
                updatedList.add(value);
                usersCol.doc(widget.uid).update({selectedType: updatedList});
                Navigator.pop(context);
              },
              child: const Text('إضافة'),
            ),
          ],
        );
      },
    );
  }
}