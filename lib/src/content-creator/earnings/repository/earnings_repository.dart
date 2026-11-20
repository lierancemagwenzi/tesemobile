import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:global_configuration/global_configuration.dart';
import 'package:http/http.dart' as http;
import 'package:smacredit/src/auth/repository/inteceptor.dart';
import 'package:smacredit/src/content-creator/earnings/models/creator_bank_detail_model.dart';
import 'package:smacredit/src/content-creator/earnings/models/payout_balance_model.dart';
import 'package:smacredit/src/content-creator/earnings/models/payout_request_model.dart';
import 'package:smacredit/src/content-creator/earnings/models/paystack_earnings_dashboard_model.dart';
import 'package:smacredit/src/content-creator/earnings/models/paystack_transaction_model.dart';
import 'package:smacredit/src/repositories/user_repository.dart';

final http.Client _client = RetryClient(http.Client());

/// Strima-only — see backend's creatorHandler.GetPaystackTransactions.
Future<List<PaystackTransaction>?> get_paystack_transactions() async {
  final String url =
      '${GlobalConfiguration().getValue('api_base_url')}/creator/paystack-transactions';
  try {
    final response = await _client
        .get(
          Uri.parse(url),
          headers: {
            HttpHeaders.authorizationHeader: 'Bearer ${currentuser.value.token}',
          },
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);
      return data
          .map((e) => PaystackTransaction.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return null;
  } catch (e) {
    if (kDebugMode) print('[get_paystack_transactions] error: $e');
    return null;
  }
}

/// Strima-only — see backend's creatorHandler.GetPaystackEarningsDashboard.
Future<PaystackEarningsDashboard?> get_paystack_earnings_dashboard() async {
  final String url =
      '${GlobalConfiguration().getValue('api_base_url')}/creator/paystack-earnings-dashboard';
  try {
    final response = await _client
        .get(
          Uri.parse(url),
          headers: {
            HttpHeaders.authorizationHeader: 'Bearer ${currentuser.value.token}',
          },
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode == 200) {
      return PaystackEarningsDashboard.fromJson(json.decode(response.body));
    }
    return null;
  } catch (e) {
    if (kDebugMode) print('[get_paystack_earnings_dashboard] error: $e');
    return null;
  }
}

/// Strima-only — see backend's creatorHandler.GetPayoutBalance.
Future<PayoutBalance?> get_payout_balance() async {
  final String url =
      '${GlobalConfiguration().getValue('api_base_url')}/creator/payout-balance';
  try {
    final response = await _client
        .get(
          Uri.parse(url),
          headers: {
            HttpHeaders.authorizationHeader: 'Bearer ${currentuser.value.token}',
          },
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode == 200) {
      return PayoutBalance.fromJson(json.decode(response.body));
    }
    return null;
  } catch (e) {
    if (kDebugMode) print('[get_payout_balance] error: $e');
    return null;
  }
}

/// Strima-only — see backend's creatorHandler.GetMyPayoutRequests.
Future<List<PayoutRequest>?> get_my_payout_requests() async {
  final String url =
      '${GlobalConfiguration().getValue('api_base_url')}/creator/payout-requests';
  try {
    final response = await _client
        .get(
          Uri.parse(url),
          headers: {
            HttpHeaders.authorizationHeader: 'Bearer ${currentuser.value.token}',
          },
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);
      return data.map((e) => PayoutRequest.fromJson(e as Map<String, dynamic>)).toList();
    }
    return null;
  } catch (e) {
    if (kDebugMode) print('[get_my_payout_requests] error: $e');
    return null;
  }
}

/// Strima-only — see backend's creatorHandler.RequestPayout. Returns a record so the caller can
/// surface the backend's specific validation message (min amount / insufficient balance / etc.)
/// rather than a generic failure, matching the ({data, errorMessage}) pattern used by the
/// Paystack purchase repository functions.
Future<({PayoutRequest? data, String? errorMessage})> request_payout(
  Map<String, dynamic> map,
) async {
  final String url =
      '${GlobalConfiguration().getValue('api_base_url')}/creator/payout-requests';
  try {
    final response = await _client
        .post(
          Uri.parse(url),
          headers: {
            HttpHeaders.contentTypeHeader: 'application/json',
            HttpHeaders.authorizationHeader: 'Bearer ${currentuser.value.token}',
          },
          body: json.encode(map),
        )
        .timeout(const Duration(seconds: 30));
    final body = json.decode(response.body);
    if (response.statusCode == 200) {
      return (data: PayoutRequest.fromJson(body['payoutRequest']), errorMessage: null);
    }
    return (data: null, errorMessage: body['message'] as String?);
  } catch (e) {
    if (kDebugMode) print('[request_payout] error: $e');
    return (data: null, errorMessage: null);
  }
}

/// Strima-only — see backend's creatorHandler.GetBankDetails. Null `data` with a null
/// `errorMessage` means "not set up yet" (not an error) vs an actual failure.
Future<CreatorBankDetail?> get_bank_details() async {
  final String url =
      '${GlobalConfiguration().getValue('api_base_url')}/creator/bank-details';
  try {
    final response = await _client
        .get(
          Uri.parse(url),
          headers: {
            HttpHeaders.authorizationHeader: 'Bearer ${currentuser.value.token}',
          },
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode == 200) {
      final body = json.decode(response.body);
      final bankDetail = body['bankDetail'];
      return bankDetail != null ? CreatorBankDetail.fromJson(bankDetail) : null;
    }
    return null;
  } catch (e) {
    if (kDebugMode) print('[get_bank_details] error: $e');
    return null;
  }
}

/// Strima-only — see backend's creatorHandler.SaveBankDetails (create-or-update).
Future<({CreatorBankDetail? data, String? errorMessage})> save_bank_details(
  Map<String, dynamic> map,
) async {
  final String url =
      '${GlobalConfiguration().getValue('api_base_url')}/creator/bank-details';
  try {
    final response = await _client
        .post(
          Uri.parse(url),
          headers: {
            HttpHeaders.contentTypeHeader: 'application/json',
            HttpHeaders.authorizationHeader: 'Bearer ${currentuser.value.token}',
          },
          body: json.encode(map),
        )
        .timeout(const Duration(seconds: 30));
    final body = json.decode(response.body);
    if (response.statusCode == 200) {
      return (data: CreatorBankDetail.fromJson(body['bankDetail']), errorMessage: null);
    }
    return (data: null, errorMessage: body['message'] as String?);
  } catch (e) {
    if (kDebugMode) print('[save_bank_details] error: $e');
    return (data: null, errorMessage: null);
  }
}
