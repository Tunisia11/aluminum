enum ChatRole { user, assistant, system }

extension ChatRoleX on ChatRole {
  String get label {
    switch (this) {
      case ChatRole.user:
        return 'Client';
      case ChatRole.assistant:
        return 'AI Architect';
      case ChatRole.system:
        return 'System';
    }
  }
}
