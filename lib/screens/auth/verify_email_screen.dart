import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import '../../services/firebase_service.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final codeC = TextEditingController();
  bool loading = false;
  late String uid;
  late String email;
  String? demoCode; // للعرض فقط حتى تُجرّب محليًا

  void msg(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  void didChangeDependencies() {
    final args = ModalRoute.of(context)!.settings.arguments as Map?;
    email = args?['email'] ?? '';
    uid   = args?['uid'] ?? FirebaseService.currentUser!.uid;
    demoCode = args?['code']; // نعرضه للمحاكاة
    super.didChangeDependencies();
  }

  Future<void> _verify() async {
    setState(()=> loading = true);
    final ok = await FirebaseService.instance.verifyEmailCode(uid: uid, code: codeC.text.trim(), purpose: 'verify');
    setState(()=> loading = false);
    if (!ok) { msg('الرمز غير صحيح'); return; }
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/shell', (r)=> false);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('تأكيد البريد')),
        body: Padding(
          padding: EdgeInsets.all(6.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('أدخل الرمز المرسل إلى بريدك: $email', style: t.bodyLarge),
              if (demoCode != null) ...[
                SizedBox(height: 1.h),
                Text('رمز تجريبي (محاكاة): $demoCode', style: t.bodySmall?.copyWith(color: Colors.grey)),
              ],
              SizedBox(height: 3.h),
              TextField(
                controller: codeC,
                decoration: const InputDecoration(labelText: 'الرمز', border: OutlineInputBorder()),
                keyboardType: TextInputType.number,
              ),
              SizedBox(height: 2.h),
              SizedBox(
                width: double.infinity, height: 6.h,
                child: ElevatedButton(
                  onPressed: loading? null : _verify,
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5B9F91)),
                  child: loading? const CircularProgressIndicator(color: Colors.white) : const Text('تأكيد', style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
