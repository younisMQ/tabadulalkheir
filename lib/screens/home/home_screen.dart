import 'dart:io';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:iconsax/iconsax.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sizer/sizer.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  final types = const ['عامة', 'تعليم', 'طوارئ'];
  Position? _currentPosition;

  final List<Map<String, dynamic>> localPosts = [];
  final String currentUserId = ''; // سيتم استبدالها بمعرف المستخدم الحقيقي
  final String currentUserName =
      'مستخدم'; // سيتم استبدالها باسم المستخدم الحقيقي
  final String? currentUserImage =
      null; // سيتم استبدالها بصورة المستخدم الحقيقي
  final double currentUserRating =
      4.0; // سيتم استبدالها بتقييم المستخدم الحقيقي

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    _getUserLocation();
  }

  Future<void> _getUserLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }

    if (permission == LocationPermission.deniedForever) return;

    Position position = await Geolocator.getCurrentPosition();
    setState(() => _currentPosition = position);
  }

  // دالة حساب المسافة باستخدام Haversine formula
  // ignore: unused_element
  double _calculateDistance(GeoPoint postLocation) {
    if (_currentPosition == null) return 0.0;

    const double earthRadius = 6371; // نصف قطر الأرض بالكيلومتر

    double lat1 = _currentPosition!.latitude * pi / 180;
    double lon1 = _currentPosition!.longitude * pi / 180;
    double lat2 = postLocation.latitude * pi / 180;
    double lon2 = postLocation.longitude * pi / 180;

    double dLat = lat2 - lat1;
    double dLon = lon2 - lon1;

    double a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2);
    double c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return earthRadius * c;
  }

  Future<void> _addLocalPost(File? image, String? text, String type) async {
    if (image == null && (text == null || text.isEmpty)) return;

    GeoPoint? location;
    if (_currentPosition != null) {
      location = GeoPoint(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
      );
    }

    final postData = {
      "userId": currentUserId,
      "ownerName": currentUserName,
      "ownerImage": currentUserImage,
      "ownerRating": currentUserRating,
      "imagePath": image?.path,
      "text": text,
      "type": type,
      "location": location,
      "createdAt": FieldValue.serverTimestamp(),
    };

    final docRef = await FirebaseFirestore.instance
        .collection("posts")
        .add(postData);

    setState(() {
      localPosts.insert(0, {
        "id": docRef.id,
        ...postData,
        "createdAt": DateTime.now(),
      });
    });
  }

  void _openAddPostSheet() async {
    final textController = TextEditingController();
    final picker = ImagePicker();
    File? selectedImage;
    String selectedType = types[0];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            left: 16,
            right: 16,
            top: 16,
          ),
          child: StatefulBuilder(
            builder: (ctx, setModal) {
              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "منشور جديد",
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedType,
                      items: types
                          .map(
                            (t) => DropdownMenuItem(value: t, child: Text(t)),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModal(() => selectedType = val);
                        }
                      },
                      decoration: const InputDecoration(
                        labelText: "اختر نوع المنشور",
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: textController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: "أكتب شيئًا...",
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () async {
                        final picked = await picker.pickImage(
                          source: ImageSource.gallery,
                        );
                        if (picked != null) {
                          setModal(() {
                            selectedImage = File(picked.path);
                          });
                        }
                      },
                      child: Container(
                        height: 150,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade400),
                          borderRadius: BorderRadius.circular(12),
                          color: Colors.grey.shade100,
                        ),
                        alignment: Alignment.center,
                        child: selectedImage == null
                            ? const Icon(Icons.add_a_photo, size: 40)
                            : Image.file(selectedImage!, fit: BoxFit.cover),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      icon: const Icon(Iconsax.send),
                      label: const Text("نشر"),
                      onPressed: () {
                        _addLocalPost(
                          selectedImage,
                          textController.text,
                          selectedType,
                        );
                        Navigator.pop(ctx);
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _deleteLocalPost(Map<String, dynamic> post) async {
    setState(() {
      localPosts.removeWhere((p) => p['id'] == post['id']);
    });
    if (post['id'] != null) {
      await FirebaseFirestore.instance
          .collection("posts")
          .doc(post['id'])
          .delete();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      const Tab(
        icon: Icon(Icons.public, color: Color(0xFF5B9F91)),
        text: "عام",
      ),
      const Tab(
        icon: Icon(Icons.school, color: Color(0xFF5B9F91)),
        text: "تعليم",
      ),
      const Tab(
        icon: Icon(Icons.warning_rounded, color: Color(0xFF5B9F91)),
        text: "طوارئ",
      ),
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('تبادل الخير'),
              Image.asset('assets/images/younis.png', height: 12.h),
            ],
          ),
          bottom: TabBar(
            controller: _tab,
            tabs: tabs,
            indicatorColor: const Color(0xFF5B9F91),
            labelColor: Colors.black,
          ),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: _openAddPostSheet,
          backgroundColor: const Color(0xFF5B9F91),
          child: const Icon(Iconsax.add, color: Colors.white),
        ),
        body: TabBarView(
          controller: _tab,
          children: List.generate(
            3,
            (i) => _PostsList(
              type: types[i],
              localPosts: localPosts,
              currentUserId: currentUserId,
              currentPosition: _currentPosition,
              onDelete: _deleteLocalPost,
            ),
          ),
        ),
      ),
    );
  }
}

class _PostsList extends StatelessWidget {
  const _PostsList({
    required this.type,
    required this.localPosts,
    required this.currentUserId,
    required this.currentPosition,
    required this.onDelete,
  });

  final String type;
  final List<Map<String, dynamic>> localPosts;
  final String currentUserId;
  final Position? currentPosition;
  final Function(Map<String, dynamic>) onDelete;

  double _calculateDistance(GeoPoint? postLocation) {
    if (currentPosition == null || postLocation == null) return 0.0;

    const double earthRadius = 6371; // نصف قطر الأرض بالكيلومتر

    double lat1 = currentPosition!.latitude * pi / 180;
    double lon1 = currentPosition!.longitude * pi / 180;
    double lat2 = postLocation.latitude * pi / 180;
    double lon2 = postLocation.longitude * pi / 180;

    double dLat = lat2 - lat1;
    double dLon = lon2 - lon1;

    double a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2);
    double c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return earthRadius * c;
  }

  @override
  Widget build(BuildContext context) {
    final q = FirebaseFirestore.instance
        .collection('posts')
        .where('type', isEqualTo: type)
        .orderBy('createdAt', descending: true);

    return StreamBuilder<QuerySnapshot>(
      stream: q.snapshots(),
      builder: (c, s) {
        final docs = s.data?.docs ?? [];
        var allPosts = [
          ...docs.map((d) {
            final data = d.data() as Map<String, dynamic>;
            return data;
          }),
        ];

        // ترتيب المنشورات حسب القرب إذا كان الموقع متاحًا
        if (currentPosition != null) {
          allPosts.sort((a, b) {
            final aLoc = a['location'] as GeoPoint?;
            final bLoc = b['location'] as GeoPoint?;
            final aDist = _calculateDistance(aLoc);
            final bDist = _calculateDistance(bLoc);
            return aDist.compareTo(bDist);
          });
        }

        if (s.connectionState == ConnectionState.waiting && allPosts.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (allPosts.isEmpty) {
          return const Center(child: Text('لا توجد منشورات بعد'));
        }

        return ListView.builder(
          padding: EdgeInsets.all(4.w),
          itemCount: allPosts.length,
          itemBuilder: (_, i) {
            final d = allPosts[i];
            final File? img = (d['image'] is File)
                ? d['image']
                : (d['imagePath'] != null ? File(d['imagePath']) : null);
            final isMine = d['userId'] == currentUserId;
            final distance = _calculateDistance(d['location']);

            return Card(
              margin: const EdgeInsets.symmetric(vertical: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // معلومات الناشر
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: Colors.teal[50],
                          radius: 20,
                          backgroundImage: d['ownerImage'] != null
                              ? NetworkImage(d['ownerImage'])
                              : null,
                          child: d['ownerImage'] == null
                              ? const Icon(
                                  Icons.person,
                                  color: Color(0xFF5B9F91),
                                )
                              : null,
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              d['ownerName'] ?? "مستخدم",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            Row(
                              children: List.generate(
                                5,
                                (i) => Icon(
                                  i < (d['ownerRating'] ?? 0)
                                      ? Icons.star
                                      : Icons.star_border,
                                  color: Colors.amber,
                                  size: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        if (isMine)
                          PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == "delete") onDelete(d);
                            },
                            itemBuilder: (ctx) => const [
                              PopupMenuItem(
                                value: "delete",
                                child: Text("حذف"),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // المسافة إذا كان الموقع متاحًا
                    if (d['location'] != null && currentPosition != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.location_on,
                              size: 16,
                              color: Colors.grey,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${distance.toStringAsFixed(1)} كم',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),

                    // نص المنشور
                    if (d['text'] != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Text(
                          d['text'],
                          style: const TextStyle(fontSize: 15),
                        ),
                      ),

                    // صورة المنشور
                    if (img != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          img,
                          height: 200,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),

                    const SizedBox(height: 8),

                    // أزرار التفاعل
                    if (!isMine)
                      Row(
                        children: [
                          TextButton.icon(
                            icon: const Icon(Icons.handshake),
                            label: const Text("طلب"),
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (_) => AlertDialog(
                                  title: const Text("طلب مقايضة"),
                                  content: const Text(
                                    "سيتم إرسال طلب لصاحب المنشور.",
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text("إغلاق"),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        Navigator.pop(context);
                                        // هنا يمكنك إضافة منطق إنشاء الدردشة
                                      },
                                      child: const Text("تأكيد"),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          TextButton.icon(
                            icon: const Icon(Icons.report),
                            label: const Text("إبلاغ"),
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (_) => AlertDialog(
                                  title: const Text("إبلاغ"),
                                  content: const Text("تم إرسال الإبلاغ."),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text("حسناً"),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
