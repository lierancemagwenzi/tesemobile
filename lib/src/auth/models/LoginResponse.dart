



import '../../models/UserModel.dart';

class LoginResponseModel{
  String? message;
   UserModel?  userModel;
  // True when the server actually sent an OTP that must be verified before
  // proceeding (always true for creators; only true for clients when their
  // account/channel isn't verified yet). False/omitted means the login is
  // already complete and the app can go straight to the dashboard.
  bool requiresOtp;


  LoginResponseModel({this.message, this.userModel, this.requiresOtp = false});


}