import '../../src/content-creator/models/channel_model.dart';

class VideoResponse {
  final bool? success;
  final List<Video>? data;
  final Pagination? pagination;

  VideoResponse({this.success, this.data, this.pagination});

  factory VideoResponse.fromJson(Map<String, dynamic> json) {
    return VideoResponse(
      success: json['success'],
      data: json['data'] != null
          ? (json['data'] as List).map((i) => Video.fromJson(i)).toList()
          : null,
      pagination: json['pagination'] != null
          ? Pagination.fromJson(json['pagination'])
          : null,
    );
  }
}



class Pagination {
  final int? total;
  final int? currentPage;
  final int? totalPages;
  final bool? hasNextPage;

  Pagination({this.total, this.currentPage, this.totalPages, this.hasNextPage});

  factory Pagination.fromJson(Map<String, dynamic> json) {
    return Pagination(
      total: json['total'],
      currentPage: json['currentPage'],
      totalPages: json['totalPages'],
      hasNextPage: json['hasNextPage'],
    );
  }
}