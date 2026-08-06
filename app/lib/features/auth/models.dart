class WelcomeVoucher {
  const WelcomeVoucher({
    required this.voucherId,
    required this.code,
    required this.validUntil,
  });

  factory WelcomeVoucher.fromJson(Map<String, dynamic> json) {
    return WelcomeVoucher(
      voucherId: json['voucherId'] as String,
      code: json['code'] as String,
      validUntil: DateTime.parse(json['validUntil'] as String),
    );
  }

  final String voucherId;
  final String code;
  final DateTime validUntil;
}

class RegisterMemberResult {
  const RegisterMemberResult({
    required this.memberId,
    required this.stampBalance,
    required this.alreadyRegistered,
    this.welcomeVoucher,
  });

  factory RegisterMemberResult.fromJson(Map<String, dynamic> json) {
    final voucherJson = json['welcomeVoucher'] as Map<String, dynamic>?;
    return RegisterMemberResult(
      memberId: json['memberId'] as String,
      stampBalance: (json['stampBalance'] as num).toInt(),
      alreadyRegistered: json['alreadyRegistered'] as bool? ?? false,
      welcomeVoucher: voucherJson == null
          ? null
          : WelcomeVoucher.fromJson(voucherJson),
    );
  }

  final String memberId;
  final int stampBalance;
  final bool alreadyRegistered;
  final WelcomeVoucher? welcomeVoucher;
}

class MemberProfile {
  const MemberProfile({
    required this.memberId,
    required this.name,
    required this.email,
    required this.phone,
    required this.joinDate,
    required this.stampBalance,
    this.dob,
    this.preferredOutletId,
  });

  factory MemberProfile.fromJson(Map<String, dynamic> json) {
    return MemberProfile(
      memberId: json['memberId'] as String,
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      joinDate: json['joinDate'] as String? ?? '',
      stampBalance: (json['stampBalance'] as num?)?.toInt() ?? 0,
      dob: json['dob'] as String?,
      preferredOutletId: json['preferredOutletId'] as String?,
    );
  }

  final String memberId;
  final String name;
  final String email;
  final String phone;
  final String joinDate;
  final int stampBalance;
  final String? dob;
  final String? preferredOutletId;
}
