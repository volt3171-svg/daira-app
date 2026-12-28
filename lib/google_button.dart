import 'package:flutter/material.dart';
import 'strings.dart';

/// اللينك اللي جوجل بيرجع عليه جوه التطبيق (الطريقة القديمة بالمتصفح).
const kGoogleRedirect = 'com.daira.app://login-callback';

/// Web client ID بتاع مشروع جوجل (daira-138bf) — نفس الـclient اللي
/// إعداد جوجل في Supabase بيستخدمه. لما يتكتب هنا، تسجيل الدخول بيبقى
/// جوه التطبيق (google_sign_in → idToken) ومش بيفتح متصفح.
const kGoogleServerClientId =
    '234938698286-pfemoprm6ifdiovtvi5suarei49f16s5.apps.googleusercontent.com';

/// زرار «التسجيل بحساب جوجل».
///
/// علامة جوجل الرسمية جوه دايرا بيضا، والزرار بنفس شكل وحواف أزرار التطبيق
/// التانية، عشان يبان جزء من الشاشة ومش زرار غريب.
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({super.key, this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final dark = t.brightness == Brightness.dark;
    final line = (dark ? Colors.white : Colors.black).withValues(alpha: 0.10);
    final ink = dark ? const Color(0xFFECF1F6) : const Color(0xFF1B1E27);

    return SizedBox(
      height: 56,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: dark ? Colors.white.withValues(alpha: 0.04) : Colors.white,
          side: BorderSide(color: line),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 26,
            height: 26,
            decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
            padding: const EdgeInsets.all(4),
            child: Image.asset('assets/google_g.png', filterQuality: FilterQuality.high),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              T('google_signup'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: ink),
            ),
          ),
        ]),
      ),
    );
  }
}
