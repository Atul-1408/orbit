import sqlite3
from typing import List
from mcp.server.fastmcp import FastMCP

# Initialize the MCP Server with the name "Orbit"
mcp = FastMCP("Orbit")

DB_PATH = "../orbit.db"

def get_db_connection():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    return conn

@mcp.tool()
def query_database(query: str) -> str:
    """
    Executes a read-only SQL query on the Orbit SQLite database.
    Useful for checking user stats, journal entries, or financial data.
    """
    # Security: purely for demonstration. In production, validate this strictly!
    if "DROP" in query.upper() or "DELETE" in query.upper() or "INSERT" in query.upper():
        return "Error: Read-only access permitted via MCP."
    
    try:
        conn = get_db_connection()
        cursor = conn.cursor()
        cursor.execute(query)
        rows = cursor.fetchall()
        conn.close()
        
        # Convert rows to a simple string format
        result = [dict(row) for row in rows]
        return str(result)
    except Exception as e:
        return f"Database Error: {str(e)}"

@mcp.tool()
def get_recent_journal_moods(limit: int = 5) -> str:
    """
    Fetches the mood and sentiment scores from the most recent journal entries.
    """
    query = f"""
    SELECT date, content, mood, sentiment_score 
    FROM journal_entries 
    ORDER BY date DESC 
    LIMIT {limit}
    """
    return query_database(query)

@mcp.tool()
def get_financial_summary() -> str:
    """
    Calculates total income, expenses, and current savings.
    """
    query = """
    SELECT 
        SUM(CASE WHEN type='income' THEN amount ELSE 0 END) as total_income,
        SUM(CASE WHEN type='expense' THEN amount ELSE 0 END) as total_expense
    FROM transactions
    """
    return query_database(query)

if __name__ == "__main__":
    # This runs the server over Standard Input/Output (stdio) which AI clients use
    mcp.run()
