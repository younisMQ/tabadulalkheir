import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../services/firebase_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final emailC = TextEditingController();
  final passC = TextEditingController();
  bool isLoading = false;

  void showMessage(String m) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(m), behavior: SnackBarBehavior.floating),
  );

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => isLoading = true);
    try {
      await FirebaseService.instance.loginWithEmail(
        emailC.text.trim(),
        passC.text.trim(),
      );
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/shell');
    } on FirebaseAuthException catch (e) {
      String errorMessage = 'حدث خطأ أثناء تسجيل الدخول';

      switch (e.code) {
        case 'user-not-found':
          errorMessage = 'لا يوجد حساب مرتبط بهذا البريد الإلكتروني';
          break;
        case 'wrong-password':
          errorMessage = 'كلمة المرور غير صحيحة';
          break;
        case 'invalid-email':
          errorMessage = 'البريد الإلكتروني غير صالح';
          break;
        case 'user-disabled':
          errorMessage = 'هذا الحساب معطل من قبل الإدارة';
          break;
        case 'too-many-requests':
          errorMessage = 'عدد محاولات تسجيل الدخول كثيرة، يرجى المحاولة لاحقاً';
          break;
        case 'operation-not-allowed':
          errorMessage = 'تسجيل الدخول بالبريد الإلكتروني غير مفعل';
          break;
        case 'network-request-failed':
          errorMessage = 'خطأ في الاتصال بالإنترنت';
          break;
      }

      showMessage(errorMessage);
    } catch (_) {
      showMessage('حدث خطأ غير متوقع أثناء تسجيل الدخول');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _google() async {
    setState(() => isLoading = true);
    try {
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        setState(() => isLoading = false);
        return;
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // تسجيل الدخول أو إنشاء حساب جديد
      final UserCredential userCredential = await FirebaseAuth.instance
          .signInWithCredential(credential);

      // إذا كان المستخدم جديدًا
      if (userCredential.additionalUserInfo?.isNewUser ?? false) {
        final User? user = userCredential.user;
        if (user != null) {
          // حفظ بيانات المستخدم في Firestore
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .set({
                'name': user.displayName ?? 'مستخدم',
                'email': user.email,
                'image': user.photoURL,
                'createdAt': FieldValue.serverTimestamp(),
                'rating': 0,
              });
        }
      }

      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/shell');
    } on FirebaseAuthException catch (e) {
      String errorMessage = 'فشل تسجيل الدخول عبر Google';

      switch (e.code) {
        case 'account-exists-with-different-credential':
          errorMessage = 'يوجد حساب آخر بنفس البريد الإلكتروني';
          break;
        case 'network-request-failed':
          errorMessage = 'خطأ في الاتصال بالإنترنت';
          break;
        case 'user-disabled':
          errorMessage = 'هذا الحساب معطل من قبل الإدارة';
          break;
        case 'operation-not-allowed':
          errorMessage = 'تسجيل الدخول عبر Google غير مفعل';
          break;
        default:
          errorMessage = 'حدث خطأ غير متوقع: ${e.message}';
      }

      showMessage(errorMessage);
    } catch (e) {
      showMessage('حدث خطأ أثناء تسجيل الدخول عبر Google: ${e.toString()}');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _reset() async {
    Navigator.pushNamed(context, '/reset-password');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  SizedBox(height: 3.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Text(
                        'سجل دخولك للبدء بتبادل الخير',
                        textAlign: TextAlign.center,
                        style: t.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          fontSize: 11.sp,
                        ),
                      ),
                      Icon(Icons.handshake, color: Colors.teal, size: 4.h),
                      Image.asset('assets/images/yoo.png', height: 13.h),
                    ],
                  ),
                  SizedBox(height: 5.h),
                  TextFormField(
                    controller: emailC,
                    keyboardType: TextInputType.emailAddress,
                    decoration: _input('البريد الإلكتروني'),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'الرجاء إدخال البريد الإلكتروني';
                      }
                      if (!v.contains('@') || !v.contains('.')) {
                        return 'البريد الإلكتروني غير صالح';
                      }
                      return null;
                    },
                    style: t.bodyMedium,
                  ),
                  SizedBox(height: 2.h),
                  TextFormField(
                    controller: passC,
                    obscureText: true,
                    decoration: _input('كلمة المرور'),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'الرجاء إدخال كلمة المرور';
                      }
                      if (v.length < 6) {
                        return 'يجب أن تحتوي كلمة المرور على 6 أحرف على الأقل';
                      }
                      return null;
                    },
                    style: t.bodyMedium,
                  ),
                  SizedBox(height: 2.h),
                  SizedBox(
                    width: double.infinity,
                    height: 6.h,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(2.w),
                        ),
                      ),
                      onPressed: isLoading ? null : _login,
                      child: isLoading
                          ? SizedBox(
                              width: 4.h,
                              height: 4.h,
                              child: const CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              'تسجيل الدخول',
                              style: t.labelLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 11.sp,
                              ),
                            ),
                    ),
                  ),
                  SizedBox(height: 1.5.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      TextButton(
                        onPressed: _reset,
                        child: Text(
                          'هل نسيت كلمة المرور؟',
                          style: t.bodySmall?.copyWith(
                            color: Colors.grey[700],
                            fontSize: 9.sp,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 2.h),
                  Row(
                    children: [
                      const Expanded(child: Divider()),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 2.w),
                        child: Text(
                          'أو سجل مع',
                          style: t.bodySmall?.copyWith(fontSize: 9.sp),
                        ),
                      ),
                      const Expanded(child: Divider()),
                    ],
                  ),
                  SizedBox(height: 2.h),
                  SizedBox(
                    width: 50.w,
                    child: ElevatedButton.icon(
                      icon: Image.asset(
                        'assets/images/google.png',
                        height: 3.h,
                      ),
                      label: Text(
                        'Google',
                        style: t.bodyMedium?.copyWith(fontSize: 10.sp),
                      ),
                      onPressed: isLoading ? null : _google,
                      style: ElevatedButton.styleFrom(
                        foregroundColor: Colors.black87,
                        backgroundColor: Colors.grey[200],
                        padding: EdgeInsets.symmetric(vertical: 1.5.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(2.w),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 3.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'ليس لديك حساب؟',
                        style: t.bodySmall?.copyWith(fontSize: 9.sp),
                      ),
                      TextButton(
                        onPressed: () =>
                            Navigator.pushNamed(context, '/register'),
                        child: Text(
                          'إنشاء حساب',
                          style: t.bodySmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.teal,
                            fontSize: 9.sp,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _input(String label) {
    return InputDecoration(
      focusedBorder: const OutlineInputBorder(
        borderSide: BorderSide(color: Color(0xFF5B9F91)),
      ),
      labelText: label,
      labelStyle: TextStyle(
        decorationColor: Colors.black54,
        fontFamily: 'Almarai',
        fontSize: 10.sp,
      ),
      hintStyle: TextStyle(
        decorationColor: Colors.black54,
        fontFamily: 'Almarai',
        fontSize: 9.sp,
      ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    );
  }
}
