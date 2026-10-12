import '../../core/age_group.dart';
import '../../core/profile.dart';

/// Phụ huynh được xem gì về một hồ sơ (ma trận quyền xem, idea/08-gia-dinh.md §5.4).
enum ParentAccess {
  /// 🐑 🕊️: toàn bộ tiến độ, huy hiệu, nhật ký, ý nguyện.
  full,

  /// 🔥 đã đồng ý chia sẻ: chỉ "có làm hay không" (số ngày cầu nguyện, đi lễ). Không bao giờ thấy nội dung.
  activityOnly,

  /// 🔥 chưa chọn chia sẻ: chỉ một dòng trung tính, không cảnh báo, không gây áp lực.
  none,
}

ParentAccess parentAccessFor(ChildProfile p) {
  if (p.ageGroup.parentCanReadJournal) return ParentAccess.full;
  return p.shareActivityWithParent ? ParentAccess.activityOnly : ParentAccess.none;
}

/// Các phần tiến độ không chứa nội dung riêng tư — được sao lưu cho cả hồ sơ 🔥.
/// (Nhật ký, ý nguyện và khoá tự do `extra` của 🔥 không bao giờ rời khỏi máy qua khu phụ huynh.)
const teenShareableProgressKeys = {
  'days',
  'cards',
  'flowers',
  'offerings',
  'saints',
  'badges',
  'lessonsDone',
  'memorized',
  'deceased',
  'lentBeans',
  'jesseOpened',
  'straws',
  'missionsDone',
};

/// Phần riêng tư của 🔥 được giữ nguyên trên máy khi khôi phục.
const teenPrivateProgressKeys = {'journal', 'intentions', 'extra'};

bool isTeenGroupName(Object? ageGroup) => ageGroup == AgeGroup.monDe.name;
