/// Schema definitions, table names, column names, and index definitions
/// for the SQLite local database.
class DatabaseSchema {
  static const int version = 1;
  static const String databaseName = 'reader_app.db';

  // Table names
  static const String tableBooks = 'books';
  static const String tableReadingProgress = 'reading_progress';
  static const String tableBookmarks = 'bookmarks';
  static const String tableTextHighlights = 'text_highlights';
  static const String tableSavedExplanations = 'saved_explanations';
  static const String tableConversations = 'conversations';
  static const String tableChatMessages = 'chat_messages';
  static const String tableAIProviderConfigs = 'ai_provider_configs';
  static const String tableAIModels = 'ai_models';
  static const String tableBookMemory = 'book_memory';
  static const String tableOCRPageCache = 'ocr_page_cache';

  static const List<String> createTableStatements = [
    '''
    CREATE TABLE $tableBooks (
      id TEXT PRIMARY KEY NOT NULL,
      title TEXT NOT NULL,
      file_path TEXT NOT NULL,
      file_size INTEGER NOT NULL,
      page_count INTEGER NOT NULL DEFAULT 0,
      cover_image_path TEXT,
      created_at INTEGER NOT NULL,
      last_read_at INTEGER NOT NULL
    );
    ''',
    '''
    CREATE TABLE $tableReadingProgress (
      book_id TEXT PRIMARY KEY NOT NULL,
      last_page INTEGER NOT NULL DEFAULT 1,
      last_read_percentage REAL NOT NULL DEFAULT 0.0,
      updated_at INTEGER NOT NULL,
      FOREIGN KEY (book_id) REFERENCES $tableBooks (id) ON DELETE CASCADE
    );
    ''',
    '''
    CREATE TABLE $tableBookmarks (
      id TEXT PRIMARY KEY NOT NULL,
      book_id TEXT NOT NULL,
      page_number INTEGER NOT NULL,
      title TEXT,
      note TEXT,
      created_at INTEGER NOT NULL,
      FOREIGN KEY (book_id) REFERENCES $tableBooks (id) ON DELETE CASCADE
    );
    ''',
    '''
    CREATE TABLE $tableTextHighlights (
      id TEXT PRIMARY KEY NOT NULL,
      book_id TEXT NOT NULL,
      page_number INTEGER NOT NULL,
      selected_text TEXT NOT NULL,
      rects_json TEXT,
      color_hex TEXT,
      note TEXT,
      created_at INTEGER NOT NULL,
      FOREIGN KEY (book_id) REFERENCES $tableBooks (id) ON DELETE CASCADE
    );
    ''',
    '''
    CREATE TABLE $tableSavedExplanations (
      id TEXT PRIMARY KEY NOT NULL,
      book_id TEXT NOT NULL,
      page_number INTEGER NOT NULL,
      selected_text TEXT NOT NULL,
      highlight_id TEXT,
      conversation_id TEXT,
      meaning TEXT NOT NULL,
      context TEXT NOT NULL,
      logic_reasoning TEXT NOT NULL,
      follow_up_questions_json TEXT,
      provider_id TEXT,
      model_id TEXT,
      created_at INTEGER NOT NULL,
      FOREIGN KEY (book_id) REFERENCES $tableBooks (id) ON DELETE CASCADE
    );
    ''',
    '''
    CREATE TABLE $tableConversations (
      id TEXT PRIMARY KEY NOT NULL,
      book_id TEXT NOT NULL,
      page_number INTEGER,
      selected_passage TEXT,
      title TEXT,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      FOREIGN KEY (book_id) REFERENCES $tableBooks (id) ON DELETE CASCADE
    );
    ''',
    '''
    CREATE TABLE $tableChatMessages (
      id TEXT PRIMARY KEY NOT NULL,
      conversation_id TEXT NOT NULL,
      role TEXT NOT NULL,
      content TEXT NOT NULL,
      status TEXT NOT NULL,
      model_id TEXT,
      provider_id TEXT,
      created_at INTEGER NOT NULL,
      FOREIGN KEY (conversation_id) REFERENCES $tableConversations (id) ON DELETE CASCADE
    );
    ''',
    '''
    CREATE TABLE $tableAIProviderConfigs (
      id TEXT PRIMARY KEY NOT NULL,
      name TEXT NOT NULL,
      base_url TEXT NOT NULL,
      adapter_type TEXT NOT NULL,
      is_enabled INTEGER NOT NULL DEFAULT 1,
      is_validated INTEGER NOT NULL DEFAULT 0,
      custom_headers_json TEXT,
      preferred_model_id TEXT,
      priority INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL
    );
    ''',
    '''
    CREATE TABLE $tableAIModels (
      id TEXT NOT NULL,
      provider_id TEXT NOT NULL,
      display_name TEXT NOT NULL,
      capabilities_json TEXT,
      context_length INTEGER,
      is_verified INTEGER NOT NULL DEFAULT 0,
      PRIMARY KEY (id, provider_id),
      FOREIGN KEY (provider_id) REFERENCES $tableAIProviderConfigs (id) ON DELETE CASCADE
    );
    ''',
    '''
    CREATE TABLE $tableBookMemory (
      book_id TEXT PRIMARY KEY NOT NULL,
      summary TEXT NOT NULL,
      key_concepts_json TEXT,
      updated_at INTEGER NOT NULL,
      FOREIGN KEY (book_id) REFERENCES $tableBooks (id) ON DELETE CASCADE
    );
    ''',
    '''
    CREATE TABLE $tableOCRPageCache (
      id TEXT PRIMARY KEY NOT NULL,
      book_id TEXT NOT NULL,
      page_number INTEGER NOT NULL,
      extracted_text TEXT NOT NULL,
      blocks_json TEXT,
      created_at INTEGER NOT NULL,
      FOREIGN KEY (book_id) REFERENCES $tableBooks (id) ON DELETE CASCADE
    );
    ''',
  ];

  static const List<String> createIndexStatements = [
    'CREATE INDEX idx_bookmarks_book_page ON $tableBookmarks (book_id, page_number);',
    'CREATE INDEX idx_highlights_book_page ON $tableTextHighlights (book_id, page_number);',
    'CREATE INDEX idx_explanations_book_page ON $tableSavedExplanations (book_id, page_number);',
    'CREATE INDEX idx_conversations_book ON $tableConversations (book_id);',
    'CREATE INDEX idx_chat_messages_conversation ON $tableChatMessages (conversation_id, created_at);',
    'CREATE INDEX idx_ai_models_provider ON $tableAIModels (provider_id);',
    'CREATE INDEX idx_ocr_cache_book_page ON $tableOCRPageCache (book_id, page_number);',
  ];
}
