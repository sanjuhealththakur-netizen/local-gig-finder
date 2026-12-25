import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class PhoneLoginScreen extends StatefulWidget {
 const PhoneLoginScreen({super.key});
 @override State<PhoneLoginScreen> createState()=>_PhoneLoginScreenState();
}
class _PhoneLoginScreenState extends State<PhoneLoginScreen> {
 final phone=TextEditingController(), otp=TextEditingController();
 String? verificationId; bool codeSent=false, busy=false;
 @override void dispose(){phone.dispose();otp.dispose();super.dispose();}
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Phone OTP Login')),
 body:Padding(padding:const EdgeInsets.all(20),child:Column(children:[
  TextField(controller:phone,keyboardType:TextInputType.phone,decoration:const InputDecoration(labelText:'Phone number (e.g. +97798XXXXXXXX)')),
  if(codeSent) TextField(controller:otp,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'6-digit OTP')),
  const SizedBox(height:16),
  FilledButton(onPressed:busy?null: codeSent?_verify:_send, child:Text(busy?'Please wait…':codeSent?'Verify OTP':'Send OTP')),
 ])));
 Future<void> _send() async {
  setState(()=>busy=true);
  try { await AuthService().sendOtp(phone.text.trim(), (id){ if(mounted)setState(()=>verificationId=id); }, (credential) async { await AuthService().signInWithCredential(credential); if(mounted)Navigator.pop(context); });
    if(mounted)setState(()=>codeSent=true);
  } catch(e){_error(e);} finally{if(mounted)setState(()=>busy=false);}
 }
 Future<void> _verify() async {
  if(verificationId==null)return;
  setState(()=>busy=true);
  try { await AuthService().verifyOtp(verificationId!,otp.text.trim()); if(mounted)Navigator.pop(context); }
  catch(e){_error(e);} finally{if(mounted)setState(()=>busy=false);}
 }
 void _error(Object e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e')));}
}
