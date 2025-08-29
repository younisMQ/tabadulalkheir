import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import '../../services/firebase_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _key = GlobalKey<FormState>();
  final firstC = TextEditingController();
  final lastC = TextEditingController();
  final emailC = TextEditingController();
  final passC = TextEditingController();
  final confirmC = TextEditingController();

  String country = 'العراق';
  String city = 'بغداد';
  bool loading = false;

  void msg(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _submit() async {
    if (!_key.currentState!.validate()) return;
    setState(() => loading = true);
    try {
      await FirebaseService.instance.register(
        firstName: firstC.text.trim(),
        lastName: lastC.text.trim(),
        country: country,
        city: city,
        email: emailC.text.trim(),
        password: passC.text.trim(),
      );

      // أصدر رمز تحقق (محاكاة بريد)
      final uid = FirebaseService.currentUser!.uid;
      final code = await FirebaseService.instance.issueEmailCode(
        email: emailC.text.trim(),
        purpose: 'verify',
        uid: uid,
      );

      if (!mounted) return;
      Navigator.pushReplacementNamed(
        context,
        '/verify-email',
        arguments: {
          'email': emailC.text.trim(),
          'uid': uid,
          'code': code, // نعرضه بالواجهة كمحاكاة إرسال بريد
        },
      );
    } catch (e) {
      msg('فشل إنشاء الحساب: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // ignore: unused_local_variable
    final t = Theme.of(context).textTheme;
    final cities = [
      'بغداد',
      'البصرة',
      'نينوى',
      'أربيل',
      'السليمانية',
      'النجف',
      'كربلاء',
      'ذي قار',
      'واسط',
      'ديالى',
      'كركوك',
      'صلاح الدين',
      'المثنى',
      'القادسية',
      'بابل',
      'الأنبار',
      'دهوك',
      'ميسان',
    ];
    final country = ['العراق'];
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('إنشاء حساب')),
        body: SingleChildScrollView(
          padding: EdgeInsets.all(5.w),
          child: Form(
            key: _key,
            child: Column(
              children: [
                TextFormField(
                  controller: firstC,
                  decoration: _dec('الاسم الأول'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'إلزامي' : null,
                ),
                SizedBox(height: 2.h),
                TextFormField(
                  controller: lastC,
                  decoration: _dec('الاسم الثاني'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'إلزامي' : null,
                ),
                SizedBox(height: 2.h),
                DropdownButtonFormField<String>(
                  value: country[0],
                  items: const [
                    DropdownMenuItem(value: 'العراق', child: Text('العراق')),
                  ],
                  onChanged: (_) {},
                  decoration: _dec('البلد'),
                ),
                SizedBox(height: 2.h),
                DropdownButtonFormField<String>(
                  value: city,
                  items: cities
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setState(() => city = v ?? 'بغداد'),
                  decoration: _dec('المدينة'),
                ),
                SizedBox(height: 2.h),
                TextFormField(
                  controller: emailC,
                  decoration: _dec('البريد الإلكتروني'),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'إلزامي';
                    if (!v.contains('@')) return 'بريد غير صالح';
                    return null;
                  },
                ),
                SizedBox(height: 2.h),
                TextFormField(
                  controller: passC,
                  obscureText: true,
                  decoration: _dec('كلمة المرور'),
                  validator: (v) =>
                      (v != null && v.length >= 6) ? null : '6 أحرف على الأقل',
                ),
                SizedBox(height: 2.h),
                TextFormField(
                  controller: confirmC,
                  obscureText: true,
                  decoration: _dec('تأكيد كلمة المرور'),
                  validator: (v) => (v == passC.text) ? null : 'غير متطابقة',
                ),
                SizedBox(height: 3.h),
                SizedBox(
                  width: double.infinity,
                  height: 6.h,
                  child: ElevatedButton(
                    onPressed: loading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                    ),
                    child: loading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                            'إنشاء الحساب',
                            style: TextStyle(color: Colors.white),
                          ),
                  ),
                ),
                SizedBox(height: 2.h),
                TextButton(
                  onPressed: () =>
                      Navigator.pushReplacementNamed(context, '/login'),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'لديك حساب؟ ',
                        style: TextStyle(color: Colors.black),
                      ),
                      Text(' تسجيل دخول', style: TextStyle(color: Colors.teal)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _dec(String label) => InputDecoration(
    labelText: label,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
  );
}
