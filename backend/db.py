import os
from contextlib import contextmanager

import psycopg


DATABASE_URL = os.getenv(
    "DATABASE_URL",
    "postgresql://studentbot:studentbot@localhost:5432/student_doubt_bot",
)

USE_MOCK_DB = os.getenv("USE_MOCK_DB", "false").lower() in {"1", "true", "yes", "on"}
CONNECT_TIMEOUT_SECONDS = int(os.getenv("DB_CONNECT_TIMEOUT", "2"))
_db_unavailable = False

# Mock data storage (in-memory)
_mock_data = {
    "students": [{"id": 1, "name": "Guest Student", "email": "guest@example.com", "grade": 8}],
    "subjects": [
        {"id": 1, "name": "Mathematics"},
        {"id": 2, "name": "Science"},
        {"id": 3, "name": "History"},
    ],
    "topics": [
        {"id": 1, "subject_id": 1, "name": "Algebra", "tags": ["equation", "variables"]},
        {"id": 2, "subject_id": 1, "name": "Geometry", "tags": ["angles", "shapes"]},
        {"id": 3, "subject_id": 2, "name": "Physics", "tags": ["motion", "energy"]},
        {"id": 4, "subject_id": 3, "name": "World War II", "tags": ["history", "war"]},
    ],
    "queries": [],
    "answers": [],
}


class MockCursor:
    """Mock cursor for when database is unavailable."""
    
    def __init__(self):
        self.last_query = None
        self.last_row = None
        self.last_rows = []

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc, tb):
        return False
    
    def execute(self, query: str, params: tuple = None):
        self.last_query = query.lower()
        self.last_row = None
        self.last_rows = []
        
        if "select student_id from students" in self.last_query:
            if _mock_data["students"]:
                self.last_row = (_mock_data["students"][0]["id"],)
                self.last_rows = [self.last_row]
        
        elif "insert into students" in self.last_query:
            new_id = len(_mock_data["students"]) + 1
            _mock_data["students"].append({
                "id": new_id,
                "name": params[0] if params else "Guest",
                "email": params[1] if len(params) > 1 else "guest@example.com",
                "grade": params[2] if len(params) > 2 else 8,
            })
            self.last_row = (new_id,)
            self.last_rows = [self.last_row]
        
        elif "select subject_id from subjects" in self.last_query:
            for subject in _mock_data["subjects"]:
                if subject["name"] == params[0]:
                    self.last_row = (subject["id"],)
                    self.last_rows = [self.last_row]
                    return
            raise ValueError(f"Subject not found: {params[0]}")
        
        elif "select topic_id, topic_name, concept_tags from topics" in self.last_query:
            subject_id = params[0]
            for topic in _mock_data["topics"]:
                if topic["subject_id"] == subject_id:
                    self.last_row = (topic["id"], topic["name"], topic["tags"])
                    self.last_rows = [self.last_row]
                    return
            self.last_row = None
        
        elif "select q.query_id, q.question_text" in self.last_query:
            self.last_rows = []
        
        elif "select topic_name from topics" in self.last_query:
            subject_id = params[0]
            self.last_rows = []
            for topic in _mock_data["topics"]:
                if topic["subject_id"] == subject_id:
                    self.last_rows.append((topic["name"],))
        
        elif "insert into queries" in self.last_query:
            new_id = len(_mock_data["queries"]) + 1
            _mock_data["queries"].append({"id": new_id, "query": params})
            self.last_row = (new_id,)
            self.last_rows = [self.last_row]
        
        elif "insert into answers" in self.last_query:
            _mock_data["answers"].append({"answer": params})
            self.last_rows = [()]
        
        elif "call log_user_query" in self.last_query:
            self.last_rows = [()]
    
    def fetchone(self):
        return self.last_row
    
    def fetchall(self):
        return self.last_rows


class MockConnection:
    """Mock connection for when database is unavailable."""
    
    def __init__(self):
        self._cursor = MockCursor()
    
    def cursor(self):
        return self._cursor
    
    def commit(self):
        pass
    
    def rollback(self):
        pass
    
    def close(self):
        pass


@contextmanager
def get_conn():
    global _db_unavailable

    conn = None
    use_mock = False

    try:
        if USE_MOCK_DB or _db_unavailable:
            raise psycopg.OperationalError("Mock DB enabled")

        conn = psycopg.connect(DATABASE_URL, connect_timeout=CONNECT_TIMEOUT_SECONDS)
    except Exception as e:
        _db_unavailable = True
        print(f"[INFO] Database unavailable: {e}")
        print("[INFO] Using mock database for testing...")
        conn = MockConnection()
        use_mock = True

    try:
        yield conn
        if not use_mock and hasattr(conn, "commit"):
            conn.commit()
    except Exception:
        if not use_mock and hasattr(conn, "rollback"):
            conn.rollback()
        raise
    finally:
        if hasattr(conn, "close"):
            conn.close()
