import 'package:smacredit/main.dart' as main;
import 'package:smacredit/src/auth/models/country_model.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:smacredit/client/categories/categories.dart';
import 'package:smacredit/client/channels/artist_widget.dart';
import 'package:smacredit/client/channels/category_channels.dart';
import 'package:smacredit/client/channels/channel.dart';
import 'package:smacredit/client/channels/channel_widget.dart';
import 'package:smacredit/client/channels/following_channels.dart';
import 'package:smacredit/client/channels/playlist.dart';
import 'package:smacredit/client/creators/following_creators.dart';
import 'package:smacredit/client/downloads/widgets/downloads.dart';
import 'package:smacredit/client/libary/personal_playlist_widget.dart';
import 'package:smacredit/client/libary/personal_playlists.dart';
import 'package:smacredit/client/models/dashboard_model.dart' as ds;

import 'package:smacredit/client/categories/category.dart';
import 'package:smacredit/client/creators/creator_profile.dart';
import 'package:smacredit/client/creators/creators.dart';
import 'package:smacredit/client/events/all_live_events.dart';
import 'package:smacredit/client/events/past_events.dart';
import 'package:smacredit/client/events/upcoming_events.dart';
import 'package:smacredit/client/home/dashboad.dart';
import 'package:smacredit/client/models/dashboard_model.dart';
import 'package:smacredit/client/models/media_response.dart';
import 'package:smacredit/client/models/personal_playlist.dart';
import 'package:smacredit/client/payments/transaction_history_widget.dart';
import 'package:smacredit/client/payments/visa_matercard_payment.dart';
import 'package:smacredit/client/payments/widgets/ecocash_payment.dart';
import 'package:smacredit/client/players/media_dispatecher.dart';
import 'package:smacredit/client/downloads/download_record.dart';
import 'package:smacredit/client/downloads/downloaddb.dart';
import 'package:smacredit/client/players/offline_audio_player.dart';
import 'package:smacredit/client/players/tese_audio_player.dart';
import 'package:smacredit/client/players/video_player_widget.dart';
import 'package:smacredit/client/profile/account_settings.dart';
import 'package:smacredit/client/profile/contact-us.dart';
import 'package:smacredit/client/profile/personal_details.dart';
import 'package:smacredit/client/search/search_widget.dart';
import 'package:smacredit/src/addresses/AddAddressWidget.dart';
import 'package:smacredit/src/addresses/AddNextOfKinWidget.dart';
import 'package:smacredit/src/addresses/AddressesWidget.dart';
import 'package:smacredit/src/addresses/NextOfKinModel.dart';
import 'package:smacredit/src/addresses/SignatureWidget.dart';
import 'package:smacredit/src/addresses/models/DocumentTypeModel.dart';
import 'package:smacredit/src/auth/widgets/account_type_screen.dart';
import 'package:smacredit/src/auth/widgets/landing_screen.dart';
import 'package:smacredit/src/auth/widgets/supporter_registration_screen.dart';
import 'package:smacredit/src/auth/widgets/tv_approve_screen.dart';
import 'package:smacredit/client/payments/widgets/tv_purchase_screen.dart';
import 'package:smacredit/src/auth/widgets/signup_method_screen.dart';
import 'package:smacredit/src/auth/models/sign_up_type.dart';
import 'package:smacredit/src/auth/widgets/models/CheckEmailWidget.dart';
import 'package:smacredit/src/auth/widgets/models/FirstWidget.dart';
import 'package:smacredit/src/auth/widgets/models/ForgotPasswordWidget.dart';
import 'package:smacredit/src/auth/widgets/models/IDDocumentPickerWidget.dart';
import 'package:smacredit/src/auth/widgets/models/OTPWidget.dart';
import 'package:smacredit/src/auth/widgets/models/PassportPickerWidget.dart';
import 'package:smacredit/src/auth/widgets/models/RegistrationImagesWidget.dart';
import 'package:smacredit/src/auth/widgets/models/RegistrationSelectCountry.dart';
import 'package:smacredit/src/auth/widgets/models/ResetPassword.dart';
import 'package:smacredit/src/auth/widgets/models/VerifyDetailsWidget.dart';
import 'package:smacredit/src/auth/widgets/models/client_login.dart';
import 'package:smacredit/src/auth/widgets/models/client_registration.dart';
import 'package:smacredit/src/auth/widgets/models/onboarding_widget.dart';
import 'package:smacredit/src/auth/widgets/models/policy_widget.dart';
import 'package:smacredit/src/content-creator/models/channel_model.dart';
import 'package:smacredit/src/content-creator/widgets/channel_page.dart';
import 'package:smacredit/src/content-creator/widgets/channels_widget.dart';
import 'package:smacredit/src/content-creator/widgets/create_channel.dart';
import 'package:smacredit/src/content-creator/widgets/create_playlist.dart';
import 'package:smacredit/src/content-creator/widgets/create_video.dart';
import 'package:smacredit/src/content-creator/widgets/playlist_screen.dart';
import 'package:smacredit/src/content-creator/widgets/trailer_player.dart';
import 'package:smacredit/src/content-creator/widgets/update_channe.dart';
import 'package:smacredit/src/content-creator/widgets/update_playlist.dart';
import 'package:smacredit/src/content-creator/widgets/update_video.dart';
import 'package:smacredit/src/content-creator/widgets/uploadProgress.dart';
import 'package:smacredit/src/account-management/widgets/account_management_screen.dart';
import 'package:smacredit/src/account-management/widgets/member_invites_screen.dart';
import 'package:smacredit/src/content-creator/widgets/video_description.dart';
import 'package:smacredit/src/content-creator/widgets/video_player.dart';
import 'package:smacredit/src/credit/PaymentWidget.dart';
import 'package:smacredit/src/credit/models/CreditApplication.dart';
import 'package:smacredit/src/credit/models/PaymentResponse.dart';
import 'package:smacredit/src/employment/AddEmploymentWidget.dart';
import 'package:smacredit/src/employment/EmployerDetailsWidget.dart';
import 'package:smacredit/src/employment/EmploymentHistoryWidget.dart';
import 'package:smacredit/src/employment/PendingVerificationWidget.dart';
import 'package:smacredit/src/employment/SelectCompanyWidget.dart';
import 'package:smacredit/src/employment/models/CustomerEmployerModel.dart';
import 'package:smacredit/src/employment/models/EmployerModel.dart';
import 'package:smacredit/src/expenses/CustomerExpensesWidget.dart';
import 'package:smacredit/src/home/HomeWidget.dart';
import 'package:smacredit/src/home/models/user_stats.dart';
import 'package:smacredit/src/payments/models/bank_account.dart';
import 'package:smacredit/src/payments/models/payout_model.dart';
import 'package:smacredit/src/payments/models/transaction_model.dart';
import 'package:smacredit/src/payments/widgets/client_payment_link_details.dart';
import 'package:smacredit/src/payments/widgets/create_paylink_link.dart';
import 'package:smacredit/src/payments/widgets/creator_payment_links.dart';
import 'package:smacredit/src/payments/widgets/payment_link_details.dart';
import 'package:smacredit/src/models/UserModel.dart';
import 'package:smacredit/src/notifications/widgets/notifications.dart';
import 'package:smacredit/src/payments/widgets/payout_detail.dart';
import 'package:smacredit/src/payments/widgets/payout_request.dart';
import 'package:smacredit/src/payments/widgets/transaction_detail.dart';
import 'package:smacredit/src/profile/models/account_info.dart';
import 'package:smacredit/src/profile/widgets/client_profile.dart';
import 'package:smacredit/src/profile/widgets/update_bank.dart';
import 'package:smacredit/src/profile/widgets/update_banking_info.dart';
import 'package:smacredit/src/profile/widgets/update_payment_profile.dart';
import 'package:smacredit/src/profile/widgets/update_profile_info.dart';
import 'package:smacredit/src/profile/widgets/upload_document.dart';
import 'package:smacredit/src/repositories/settings_repository.dart';
import 'package:smacredit/src/repositories/user_repository.dart';
import 'package:smacredit/src/scanner/IDScanner.dart';
import 'package:smacredit/client/shorts/shorts_screen.dart';
import 'package:smacredit/src/splash/force_update_screen.dart';
import 'package:smacredit/src/splash/splashscreen.dart';
import 'package:smacredit/src/widgets/LostWidget.dart';

import 'auth/models/RegistrationDocumentsModel.dart';
import 'credit/ProductDetailsWidget.dart';
import 'package:smacredit/src/models/UserModel.dart' as user;

import 'credit/ScanToPay.dart';

class RouteGenerator {
  static Route<dynamic> generateRoute(RouteSettings settings) {
    final args = settings.arguments;
    // Deep-link URIs must never reach the router directly — app_links handles
    // them. Swallow any full URL or /video/ path so Flutter never clears the
    // navigator stack or shows LostWidget.
    final name = settings.name ?? '';
    if (name.startsWith('http://') ||
        name.startsWith('https://') ||
        name.startsWith('/video/') ||
        name.startsWith('video/') ||
        name.startsWith('/creators/') ||
        name.startsWith('creators/') ||
        name.startsWith('/channels/') ||
        name.startsWith('channels/') ||
        name.startsWith('/tv/') ||
        name.startsWith('tv/') ||
        name.startsWith('/pay/') ||
        name.startsWith('pay/')) {
      return CupertinoPageRoute(
        builder: (_) => const SizedBox.shrink(),
        settings: settings,
      );
    }
    currentRouteName.value = settings.name;
    switch (settings.name) {
      case '/Splash':
        return CupertinoPageRoute(
          settings: const RouteSettings(name: '/Splash'),
          builder: (_) => SplashScreen(),
        );

      case '/ForceUpdate':
        final url = args is String ? args : '';
        return CupertinoPageRoute(
            builder: (_) => ForceUpdateScreen(storeUrl: url));

      //client

      case '/ClientDashboard':
        return CupertinoPageRoute(
          builder: (_) => isV1
              ? HomeWidget(index: args != null ? args as int : null)
              : ClientDashboardWidget(),
        );

      //events

      // case '/LiveEvents':
      //   return CupertinoPageRoute(builder: (_) => ViewLiveEventsWidget());

      case '/Uploads':
        return CupertinoPageRoute(builder: (_) => UploadProgressScreen());

      // case '/UpcomingEvents':
      //   return CupertinoPageRoute(
      //     builder: (_) => ViewAllUpcomingEventsWidget(),
      //   );

      case '/PastEvents':
        return CupertinoPageRoute(builder: (_) => PastEventsWidget());
      case '/Search':
        return CupertinoPageRoute(builder: (_) => SearchWidget());
      case '/Downloads':
        return CupertinoPageRoute(
          settings: const RouteSettings(name: '/Downloads'),
          builder: (_) => DownloadsScreen(),
        );

      //players
      case '/Player':
        final args = settings.arguments as Map;
        return CupertinoPageRoute(
          settings: const RouteSettings(name: '/Player'),
          builder: (_) => MediaDispatcherScreen(
            video: args['video'] as Video,
          ),
        );

      case '/OnBoarding':
        return CupertinoPageRoute(builder: (_) => OnBoardingWidget());
      case '/AccountType':
        return CupertinoPageRoute(builder: (_) => const AccountTypeScreen());
      case '/SupporterRegistration':
        return CupertinoPageRoute(
          builder: (_) => const SupporterRegistrationScreen(),
        );
      case '/SelectCountry':
        return CupertinoPageRoute(
          builder: (_) => RegistrationSelectCountryWidget(
            signUpType: args is SignUpType ? args : null,
          ),
        );

      case '/SignUpMethod':
        return CupertinoPageRoute(
          builder: (_) =>
              SignUpMethodScreen(countryModel: args as CountryModel),
        );

      case '/CheckEmail':
        final checkEmailArgs = args as Map<String, dynamic>?;
        return CupertinoPageRoute(
          builder: (_) => CheckEmailWidget(
            signUpType: checkEmailArgs?['signUpType'] as SignUpType? ??
                SignUpType.supporter,
            countryModel: checkEmailArgs?['countryModel'] as CountryModel?,
          ),
        );
      case '/Category':
        return CupertinoPageRoute(
          builder: (_) => CategoryWidget(category: args as ds.Category),
        );
      case '/CategoryExplorer':
        return CupertinoPageRoute(builder: (_) => TeseCategoryExplorer());

      case '/CreatorExplorer':
        return CupertinoPageRoute(builder: (_) => CreatorGallery());

      case '/FollowedCreators':
        return CupertinoPageRoute(builder: (_) => FollowingCreators());

      case '/PlaylistVideos':
        final args = settings.arguments as Map;

        return CupertinoPageRoute(
          builder: (_) => PlayListVideosWidget(
            playlist: args['playlist'] as Playlist,
            // channel: args['channel'] as Channel,
          ),
        );

      case '/CreatorProfile':
        return CupertinoPageRoute(
          builder: (_) => ArtistChannelStyleScreen(artist: args as user.User),
        );

      case '/PersonalDetails':
        return CupertinoPageRoute(
          builder: (_) => PersonalDetailsScreen(user: args as user.User),
        );

      case '/AccountSettings':
        return CupertinoPageRoute(builder: (_) => AccountSettingsScreen());

      case '/CreatorChannelView':
        return CupertinoPageRoute(
          builder: (_) => YouTubeStyleChannelScreen(channel: args as Channel),
        );

      case '/VideoPlayer':
        return CupertinoPageRoute(
          builder: (_) => AntMediaVideoPlayer(video: args as Video),
        );
      case '/VideoDetails':
        final args = settings.arguments as Map;
        return CupertinoPageRoute(
          builder: (_) => FullVideoDetailView(
            video: args['video'] as Video,
            channel: args['channel'] as Channel,
            playlist: args['playlist'] as Playlist,
            isTrailer: false,
            // isTrailer: args['isTrailer'] as bool,
          ),
        );

      case '/VideoTrailer':
        final args = settings.arguments as Map;
        return CupertinoPageRoute(
          settings: const RouteSettings(name: '/VideoTrailer'),
          builder: (_) => TrailerPlayerWidget(video: args['video'] as Video),
        );

      case '/UpdateProfile':
        return CupertinoPageRoute(builder: (_) => UpdateProfileScreen());

      case '/ClientProfile':
        return CupertinoPageRoute(
          builder: (_) => ClientProfileWidget(onPop: () {}),
        );

      case '/Notifications':
        return CupertinoPageRoute(builder: (_) => NotificationsScreen());
      case '/UploadDocument':
        return CupertinoPageRoute(builder: (_) => UploadDocumentWidget());

      case '/UpdateBankingDetails':
        return CupertinoPageRoute(
          builder: (_) =>
              UpdateBankingInfoWidget(accountInfo: args as AccountInfo),
        );

      case '/TransactionDetails':
        return CupertinoPageRoute(
          builder: (_) =>
              TransactionDetailScreen(transaction: args as TransactionModel),
        );
      case '/RequestPayout':
        return CupertinoPageRoute(
          builder: (_) => PayoutRequestWidget(priceModel: args as PriceModel),
        );

      case '/UpdatePaymentProfile':
        return CupertinoPageRoute(
          builder: (_) =>
              UpdatePaymentProfileScreen(accountInfo: args as AccountInfo),
        );
      case '/UpdateBank':
        return CupertinoPageRoute(
          builder: (_) => UpdateBankWidget(accountInfo: args as BankAccount),
        );
      // case '/Dashboard':
      //   return CupertinoPageRoute(
      //     builder: (_) =>
      //         currentuser.value.token == null ||
      //             currentuser.value.user?.isClient == true
      //         ? ClientDashboardWidget()
      //         : HomeWidget(index: args != null ? args as int : null),
      // );
      // case '/Dashboard':
      //   return CupertinoPageRoute(
      //     builder: (_) => HomeWidget(index: args != null ? args as int : null),
      //   );

      case '/Dashboard':
        return CupertinoPageRoute(
          builder: (_) => isV1
              ? HomeWidget(index: args != null ? args as int : null)
              : ClientDashboardWidget(index: args != null ? args as int : null),
        );
      case '/CreatePaymentLink':
        return CupertinoPageRoute(builder: (_) => CreatePaymentLinkScreen());

      case '/CreatorPaymentLinks':
        return CupertinoPageRoute(
          builder: (_) => CreatorPaymentLinksWidget(creator: args as user.User),
        );

      case '/Cat':
        return CupertinoPageRoute(
          builder: (_) => ChannelsDirectoryScreen(category: args as Category),
        );
      case '/LikedChannels':
        return CupertinoPageRoute(builder: (_) => FollowingChannelsWidget());

      case '/PaymentLinkDetails':
        Map<String, dynamic> data = args as Map<String, dynamic>;
        return CupertinoPageRoute(
          builder: (_) => PaymentLinkSuccessScreen(
            isNew: data['isNew'],
            paymentLink: data['link'],
          ),
        );

      case '/ClientPaymentLinkDetails':
        Map<String, dynamic> data = args as Map<String, dynamic>;
        return CupertinoPageRoute(
          builder: (_) => ClientPaymentLinkDetailsWidget(
            isNew: data['isNew'],
            paymentLink: data['link'],
          ),
        );

      case '/Expenses':
        return CupertinoPageRoute(builder: (_) => CustomerExpensesWidget());

      case '/ProductDetails':
        return CupertinoPageRoute(
          builder: (_) =>
              ProductDetailsWidget(application: args as CreditApplication),
        );
      case '/PayoutDetail':
        return CupertinoPageRoute(
          builder: (_) => PayoutDetailScreen(transaction: args as PayoutModel),
        );
      case '/MakePayment':
        return CupertinoPageRoute(
          builder: (_) => Paymentwidget(response: args as PaymentResponse),
        );

      case '/VisaMastercardPayment':
        final visaArgs = args as VisaPaymentArgs;
        return CupertinoPageRoute(
          builder: (_) => VisMasterCardPayment(
            response: visaArgs.response,
            method: visaArgs.method,
          ),
        );

      case '/PaymentWaitingScreen':
        return CupertinoPageRoute(
          builder: (_) => PaymentWaitingScreen(phoneNumber: args as String),
        );

      case '/ScanToPay':
        return CupertinoPageRoute(builder: (_) => const ScanToPay());
      case '/Employment':
        return CupertinoPageRoute(builder: (_) => EmploymentHistoryWidget());
      case '/IDScanner':
        return CupertinoPageRoute(builder: (_) => IDScannerWidget());
      case '/AddNextKin':
        return CupertinoPageRoute(
          builder: (_) => AddNextOfKinWidget(
            nextOfKinModel: args != null ? args as NextOfKinModel : null,
          ),
        );
      case '/Signature':
        return CupertinoPageRoute(
          builder: (_) =>
              SignatureWidget(documentTypeModel: args as DocumentTypeModel),
        );
      case '/Profile':
        return CupertinoPageRoute(builder: (_) => AddressesWidget());
      case '/Personal':
        return CupertinoPageRoute(builder: (_) => AddAddressWidget());
      case '/ForgotPassword':
        return CupertinoPageRoute(builder: (_) => ForgotPasswordWidget());
      case '/SelectCompany':
        return CupertinoPageRoute(builder: (_) => const SelectCompanyWidget());
      case '/PendingVerification':
        return CupertinoPageRoute(
          builder: (_) => const PendingVerificationWidget(),
        );
      case '/AddEmployer':
        return CupertinoPageRoute(
          builder: (_) =>
              AddEmploymentWidget(employerModel: args as EmployerModel),
        );
      case '/Employer':
        return CupertinoPageRoute(
          builder: (_) => EmployerDetailsWidget(
            customerEmployerModel: args as CustomerEmployerModel,
          ),
        );
      case '/VerifyDetails':
        return CupertinoPageRoute(
          builder: (_) => VerifyDetailsWidget(
            registrationDocumentsModel: args as RegistrationDocumentsModel,
          ),
        );
      case '/OTP':
        Map<String, dynamic> payload = args as Map<String, dynamic>;
        return CupertinoPageRoute(
          builder: (_) => OTPWidget(
            userModel: payload['user'] as UserModel,
            action: payload['action'] as String,
            identifier: payload['identifier'] as String?,
          ),
        );

      case '/ResetPassword':
        return CupertinoPageRoute(
          builder: (_) => ResetPasswordWidget(userModel: args as UserModel),
        );
      case '/RegistrationImages':
        return CupertinoPageRoute(
          builder: (_) =>
              RegistrationImagesWidget(country: args as CountryModel),
        );

      case '/ClientRegistration':
        return CupertinoPageRoute(
          builder: (_) =>
              ClientRegistrationWidget(country: args as CountryModel),
        );

      case '/IDPicker':
        return CupertinoPageRoute(builder: (_) => IDPickerWidget());

      case '/PassportPicker':
        return CupertinoPageRoute(builder: (_) => PassportPickerWidget());
      // case '/RegisterDetails':
      //   return CupertinoPageRoute(builder: (_) => RegisterDetailsWidget());
      case '/Login':
        return CupertinoPageRoute(
          builder: (_) =>
              TeseLoginScreen(message: args != null ? args as String : null),
        );

      case '/ClientLogin':
        return CupertinoPageRoute(
          builder: (_) =>
              TeseLoginScreen(message: args != null ? args as String : null),
        );

      case "/First":
        return MaterialPageRoute(
          settings: const RouteSettings(name: '/First'),
          builder: (BuildContext context) {
            return isV1 ? FirstWidget() : TeseLandingScreen();
          },
        );
      case '/TvApprove':
        return CupertinoPageRoute(
          settings: settings,
          fullscreenDialog: true,
          builder: (_) => TvApproveScreen(code: args as String),
        );
      case '/TvPurchase':
        return CupertinoPageRoute(
          settings: settings,
          fullscreenDialog: true,
          builder: (_) => TvPurchaseScreen(code: args as String),
        );
      case "/CreateChannel":
        return MaterialPageRoute(
          builder: (BuildContext context) {
            return CreateChannelPage();
          },
        );

      case "/EditChannel":
        return MaterialPageRoute(
          builder: (BuildContext context) {
            return UpdateChannelPage(channel: args as Channel);
          },
        );

      case "/Channel":
        return MaterialPageRoute(
          builder: (BuildContext context) {
            return ChannelPreview(channel: args as Channel);
          },
        );
      case "/PersonalPlaylist":
        return MaterialPageRoute(
          builder: (BuildContext context) {
            return PersonalPlaylistItemsScreen(
              personalPlaylist: args as PersonalPlaylist,
            );
          },
        );

      case "/CreatePlaylist":
        return MaterialPageRoute(
          builder: (BuildContext context) {
            return FacebookCreatePlaylist(channel: args as Channel);
          },
        );
      case "/PersonalPlaylists":
        return MaterialPageRoute(
          builder: (BuildContext context) {
            return PersonalPlaylistList();
          },
        );

      case "/TeseAudoPlayer":
        // final ar = args as Map;
        return MaterialPageRoute(
          settings: const RouteSettings(name: '/TeseAudoPlayer'),
          builder: (BuildContext context) {
            return TeseAudioPlayerScreen(
              // video: ar['video'] as Video,
              // videos: ar['videos'] != null ? ar['videos'] as List<Video> : [],
              // ads: ar['ads'] != null ? ar['ads'] as List<AdModel> : [],
              // mediaResponse: ar['media'] as MediaResponse,
            );
          },
        );

      case "/OfflineAudioPlayer":
        return MaterialPageRoute(
          settings: const RouteSettings(name: '/OfflineAudioPlayer'),
          builder: (BuildContext context) {
            return FutureBuilder<List<DownloadRecord>>(
              future: DownloadDB.getCompletedDownloads().then(
                (all) => all.where((r) => r.isMusic).toList(),
              ),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Scaffold(
                    body: Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF00D285),
                      ),
                    ),
                  );
                }
                final records = snapshot.data!;
                if (records.isEmpty) {
                  return const Scaffold(
                    body: Center(child: Text('No offline music available')),
                  );
                }
                final currentId = main.teseAudioHandler.currentVideo?.id;
                final index = records.indexWhere((r) => r.videoId == currentId);
                return OfflineAudioPlayerScreen(
                  records: records,
                  initialIndex: index < 0 ? 0 : index,
                );
              },
            );
          },
        );

      case "/UpdatePlaylist":
        return MaterialPageRoute(
          builder: (BuildContext context) {
            return UpdatePlayListWidget(playlist: args as Playlist);
          },
        );

      case "/Playlist":
        final args = settings.arguments as Map;
        return MaterialPageRoute(
          builder: (BuildContext context) {
            return UnifiedPlaylistScreen(
              playlist: args['playlist'] as Playlist,
              channel: args['channel'] as Channel,
            );
          },
        );

      case "/AddVideoScreen":
        return MaterialPageRoute(
          builder: (BuildContext context) {
            return AddVideoScreen(playlist: args as Playlist);
          },
        );

      case "/Policy":
        return MaterialPageRoute(
          builder: (BuildContext context) {
            return TesePrivacyPolicyScreen();
          },
        );
      case "/TransactionHistory":
        return MaterialPageRoute(
          builder: (BuildContext context) {
            return TransactionHistoryScreen();
          },
        );

      case "/ContactUs":
        return MaterialPageRoute(
          builder: (BuildContext context) {
            return ContactUsScreen();
          },
        );

      case "/UpdateVideoScreen":
        final args = settings.arguments as Map;
        return MaterialPageRoute(
          builder: (BuildContext context) {
            return UpdateVideoScreen(
              video: args['video'] as Video,
              channel: args['channel'] as Channel,
              playlist: args['playlist'] as Playlist,
              canSetFreePreview: args['canSetFreePreview'] as bool? ?? true,
            );
          },
        );
      case '/AccountManagement':
        return CupertinoPageRoute(
            builder: (_) => const AccountManagementScreen());

      case '/MemberInvites':
        return CupertinoPageRoute(
            builder: (_) => const MemberInvitesScreen());

      case '/ShortsScreen':
        return CupertinoPageRoute(
          settings: const RouteSettings(name: '/ShortsScreen'),
          builder: (_) => const ShortsScreen(),
        );

      case '/CreatorShortsScreen':
        final args = settings.arguments as Map<String, dynamic>?;
        return CupertinoPageRoute(
          settings: const RouteSettings(name: '/CreatorShortsScreen'),
          builder: (_) => CreatorShortsScreen(
            userId: args?['userId'] as int? ?? 0,
            creatorName: args?['creatorName'] as String?,
          ),
        );

      case "/ChannelListScreen":
        return MaterialPageRoute(
          builder: (BuildContext context) {
            return ChannelListScreen(onPop: () {});
          },
        );

      default:
        // If there is no such named route in the switch statement, e.g. /third
        return CupertinoPageRoute(builder: (_) => LostWidget());
    }
  }
}
