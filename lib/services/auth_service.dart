import 'package:firebase_auth/firebase_auth.dart';
class AuthService {
 final FirebaseAuth _auth=FirebaseAuth.instance;
 Future<void> sendOtp(String phone, void Function(String) onCodeSent, void Function(PhoneAuthCredential) onAutoVerified) async {
  if(!phone.startsWith('+')) throw ArgumentError('Use international format, e.g. +97798XXXXXXXX');
  await _auth.verifyPhoneNumber(phoneNumber:phone,timeout:const Duration(seconds:60),
   verificationCompleted:onAutoVerified,verificationFailed:(e)=>throw e,
   codeSent:(id,_)=>onCodeSent(id),codeAutoRetrievalTimeout:onCodeSent);
 }
 Future<UserCredential> verifyOtp(String id,String code)=>_auth.signInWithCredential(PhoneAuthProvider.credential(verificationId:id,smsCode:code));
 Future<UserCredential> signInWithCredential(PhoneAuthCredential c)=>_auth.signInWithCredential(c);
}
