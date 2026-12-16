import 'package:flutter/material.dart';

import '../models/local_user.dart';
import '../models/profile_post.dart';
import '../models/taken_quest_record.dart';
import '../theme/app_colors.dart';
import 'mock_quest_data.dart';

class SeedPandoerData {
  SeedPandoerData._();

  static const String userId = 'usr_pandoer';
  static const String email = 'pandoer@gmail.com';
  static const String displayName = 'pandoer';
  static const String handle = '@pandoer';
  static const String bio =
      'Lagi seru-serunya kuliah, magang kreatif, dan ngumpulin momen bareng temen. Gas terus!';

  // SHA-256('123456')
  static const String passwordHash =
      '8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92';

  static const LocalUser localUser = LocalUser(
    id: userId,
    username: email,
    passwordHash: passwordHash,
    createdAtIso: '2024-10-31T10:00:00.000',
    displayName: displayName,
    bio: bio,
  );

  static const List<TakenQuestRecord> questRecords = [
    TakenQuestRecord(
      id: 'qr_pandoer_post1',
      userId: userId,
      questId: 'q_hang_out_friends',
      questTitle: 'Hang out with friends',
      categoryId: CategoryIds.socialExperiences,
      subcategory: 'Hanging Out',
      badgeName: 'SOCIAL BUTTERFLY',
      takenAtIso: '2024-10-31T18:00:00.000',
    ),
    TakenQuestRecord(
      id: 'qr_pandoer_post3',
      userId: userId,
      questId: 'q_watch_movie',
      questTitle: 'Watch a movie',
      categoryId: CategoryIds.mediaEntertainment,
      subcategory: 'Movies & Films',
      badgeName: 'MOVIE WATCHER',
      takenAtIso: '2025-03-15T20:00:00.000',
    ),
    TakenQuestRecord(
      id: 'qr_pandoer_post4',
      userId: userId,
      questId: 'q_hang_out_friends',
      questTitle: 'Hang out with friends',
      categoryId: CategoryIds.socialExperiences,
      subcategory: 'Hanging Out',
      badgeName: 'SOCIAL BUTTERFLY',
      takenAtIso: '2026-01-27T19:00:00.000',
    ),
    TakenQuestRecord(
      id: 'qr_pandoer_post5',
      userId: userId,
      questId: 'q_graphic_design',
      questTitle: 'Make a graphic design',
      categoryId: CategoryIds.artsCreativity,
      subcategory: 'Design',
      badgeName: 'DESIGNER',
      takenAtIso: '2026-02-11T15:00:00.000',
    ),
    TakenQuestRecord(
      id: 'qr_pandoer_post6',
      userId: userId,
      questId: 'q_motion',
      questTitle: 'Create a motion graphic',
      categoryId: CategoryIds.artsCreativity,
      subcategory: 'Design',
      badgeName: 'DESIGNER',
      takenAtIso: '2026-04-23T14:00:00.000',
    ),
    TakenQuestRecord(
      id: 'qr_pandoer_post7',
      userId: userId,
      questId: 'q_motion',
      questTitle: 'Create a motion graphic',
      categoryId: CategoryIds.artsCreativity,
      subcategory: 'Design',
      badgeName: 'DESIGNER',
      takenAtIso: '2026-04-23T21:00:00.000',
    ),
    TakenQuestRecord(
      id: 'qr_pandoer_post8',
      userId: userId,
      questId: 'q_school_project',
      questTitle: 'Work on a school project',
      categoryId: CategoryIds.learningDiscovery,
      subcategory: 'Academic Activities',
      badgeName: 'ACADEMIA',
      takenAtIso: '2026-11-05T16:00:00.000',
    ),
  ];

  // Urut dari yang paling baru ke paling lama
  static const List<ProfilePost> posts = [
    ProfilePost(
      id: 'pandoer_post_8',
      userId: userId,
      displayName: displayName,
      username: handle,
      categoryLabel: 'ACADEMIA',
      categoryColor: AppColors.learningDiscovery,
      categoryIcon: Icons.school_rounded,
      activityTitle: 'Animasi Tradisional Phenakistoscope',
      date: '05/11/2026',
      caption:
          'Ngerjain tugas matkul animasi bikin animasi tradisional phenakistoscope bareng sahabat-sahabat kampus: Firas, Ipan, Hisyam, sama Hasby! Gambar manual frame demi frame, potong, terus diputar—pas gerakannya nyambung langsung auto seneng bareng. Teamwork mantap!',
      mediaUrls: [
        'Assets/Images/pandoer/post8_1.jpg',
        'Assets/Images/pandoer/post8_2.jpg',
      ],
      stats: [
        PostStat(value: 0, icon: Icons.favorite_border_rounded),
        PostStat(value: 0, icon: Icons.chat_bubble_outline_rounded),
        PostStat(value: 0, icon: Icons.share_outlined),
      ],
    ),
    ProfilePost(
      id: 'pandoer_post_7',
      userId: userId,
      displayName: displayName,
      username: handle,
      categoryLabel: 'DESIGNER',
      categoryColor: AppColors.artsCreativity,
      categoryIcon: Icons.desktop_windows_rounded,
      activityTitle: 'Revisi Bumper 30th Anniversary Plaza Senayan',
      date: '23/04/2026',
      caption:
          'Masih di hari yang sama, lanjut ngebut revisi bumper buat 30th Anniversary Plaza Senayan! Detail kecil dipoles terus biar visualnya makin elegan dan clean. Capek sih, tapi bangga banget bisa ikut garap proyek sebesar ini.',
      mediaUrls: [
        'Assets/Images/pandoer/post7_1.jpg',
        'Assets/Images/pandoer/post7_2.jpg',
        'Assets/Images/pandoer/post7_3.jpg',
        'Assets/Images/pandoer/post7_4.jpg',
      ],
      stats: [
        PostStat(value: 0, icon: Icons.favorite_border_rounded),
        PostStat(value: 0, icon: Icons.chat_bubble_outline_rounded),
        PostStat(value: 0, icon: Icons.share_outlined),
      ],
    ),
    ProfilePost(
      id: 'pandoer_post_6',
      userId: userId,
      displayName: displayName,
      username: handle,
      categoryLabel: 'DESIGNER',
      categoryColor: AppColors.artsCreativity,
      categoryIcon: Icons.desktop_windows_rounded,
      activityTitle: 'Bumper Opening Nestle Halalbihalal',
      date: '23/04/2026',
      caption:
          'Lanjut gas produksi video bumper opening buat acara Nestle Halalbihalal! Dari ngulik timeline, transisi, sampai final render semua dikebut biar pas opening acara langsung kelihatan megah dan fresh. Puas banget pas lihat hasil akhirnya!',
      mediaUrls: [
        'Assets/Images/pandoer/post6_1.jpg',
        'Assets/Images/pandoer/post6_2.jpg',
        'Assets/Images/pandoer/post6_3.jpg',
      ],
      stats: [
        PostStat(value: 0, icon: Icons.favorite_border_rounded),
        PostStat(value: 0, icon: Icons.chat_bubble_outline_rounded),
        PostStat(value: 0, icon: Icons.share_outlined),
      ],
    ),
    ProfilePost(
      id: 'pandoer_post_5',
      userId: userId,
      displayName: displayName,
      username: handle,
      categoryLabel: 'DESIGNER',
      categoryColor: AppColors.artsCreativity,
      categoryIcon: Icons.desktop_windows_rounded,
      activityTitle: 'Revisi & Visual Tambahan Event NSC',
      date: '11/02/2026',
      caption:
          'Mode standby nanganin revisi plus nyiapin materi visual tambahan buat event NSC. Walaupun kejar-kejaran sama waktu di lapangan, untungnya semua beres tepat waktu dan tampilannya makin kece. Pengalaman lapangan yang nggak bakal dilupain!',
      mediaUrls: [
        'Assets/Images/pandoer/post5_video.mp4',
        'Assets/Images/pandoer/post5_1.jpg',
      ],
      stats: [
        PostStat(value: 0, icon: Icons.favorite_border_rounded),
        PostStat(value: 0, icon: Icons.chat_bubble_outline_rounded),
        PostStat(value: 0, icon: Icons.share_outlined),
      ],
    ),
    ProfilePost(
      id: 'pandoer_post_4',
      userId: userId,
      displayName: displayName,
      username: handle,
      categoryLabel: 'SOCIAL BUTTERFLY',
      categoryColor: AppColors.socialExperiences,
      categoryIcon: Icons.people_alt_rounded,
      activityTitle: 'Makan McD Bareng Mentor Magang',
      date: '27/01/2026',
      caption:
          'Rezeki anak magang di agensi kreatif! Diajakin nongkrong santai sambil makan McD bareng mentor kerja. Makasih banyak buat Mas Bewok yang baik hati udah neraktirin McD, dan buat Mas Sem yang selalu jadi mentor keren sekaligus ngajakin gue ikut nongkrong. Seru abis!',
      mediaUrls: [
        'Assets/Images/pandoer/post4_1.jpg',
        'Assets/Images/pandoer/post4_2.jpg',
      ],
      stats: [
        PostStat(value: 0, icon: Icons.favorite_border_rounded),
        PostStat(value: 0, icon: Icons.chat_bubble_outline_rounded),
        PostStat(value: 0, icon: Icons.share_outlined),
      ],
    ),
    ProfilePost(
      id: 'pandoer_post_3',
      userId: userId,
      displayName: displayName,
      username: handle,
      categoryLabel: 'MOVIE WATCHER',
      categoryColor: AppColors.mediaEntertainment,
      categoryIcon: Icons.movie_creation_rounded,
      activityTitle: 'Nonton Mickey 17',
      date: '15/03/2025',
      caption:
          'Gas nonton Mickey 17 di bioskop, eh pas masuk studio ternyata sepi banget sampai berasa nonton sendirian. Tapi justru makin fokus nikmatin filmnya, vibe-nya unik dan seru banget buat ditonton!',
      mediaUrls: [
        'Assets/Images/pandoer/post3_1.jpg',
        'Assets/Images/pandoer/post3_2.jpg',
      ],
      stats: [
        PostStat(value: 0, icon: Icons.favorite_border_rounded),
        PostStat(value: 0, icon: Icons.chat_bubble_outline_rounded),
        PostStat(value: 0, icon: Icons.share_outlined),
      ],
    ),
    ProfilePost(
      id: 'pandoer_post_1',
      userId: userId,
      displayName: displayName,
      username: handle,
      categoryLabel: 'SOCIAL BUTTERFLY',
      categoryColor: AppColors.socialExperiences,
      categoryIcon: Icons.people_alt_rounded,
      activityTitle: 'Ngumpul Bareng Temen Kuliah',
      date: '31/10/2024',
      caption:
          'Akhirnya jadwal kuliah ketemu juga buat kumpul bareng temen-temen kampus! Dari yang awalnya cuma mau nongkrong bentar, ujung-ujungnya malah ngobrol ngalor-ngidul sampai lupa waktu. Emang paling seru kalau udah quality time bareng mereka.',
      mediaUrls: [
        'Assets/Images/pandoer/post1_1.jpg',
        'Assets/Images/pandoer/post1_2.jpg',
        'Assets/Images/pandoer/post1_3.jpg',
        'Assets/Images/pandoer/post1_4.jpg',
      ],
      stats: [
        PostStat(value: 0, icon: Icons.favorite_border_rounded),
        PostStat(value: 0, icon: Icons.chat_bubble_outline_rounded),
        PostStat(value: 0, icon: Icons.share_outlined),
      ],
    ),
  ];

  static List<ProfilePost> postsForUser(String uid) {
    if (uid == userId) return posts;
    return const [];
  }
}
