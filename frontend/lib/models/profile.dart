// Profil publik pemilik portofolio. Semua field opsional.
class Profile {
  final String? bio;
  final String? githubUrl;
  final String? linkedinUrl;
  final bool openToInternship;

  const Profile({
    this.bio,
    this.githubUrl,
    this.linkedinUrl,
    this.openToInternship = false,
  });

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
        bio: j['bio'] as String?,
        githubUrl: j['github_url'] as String?,
        linkedinUrl: j['linkedin_url'] as String?,
        openToInternship: (j['open_to_internship'] as bool?) ?? false,
      );

  // true jika ada sesuatu yang perlu ditampilkan di halaman publik
  bool get hasAny =>
      (bio != null && bio!.isNotEmpty) ||
      githubUrl != null ||
      linkedinUrl != null ||
      openToInternship;
}