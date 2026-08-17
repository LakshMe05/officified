from supabase import create_client
import os
from dotenv import load_dotenv
import logging

# Set up logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# Load environment variables
load_dotenv()

# Get Supabase credentials from environment variables
SUPABASE_URL = os.getenv("SUPABASE_URL")
SUPABASE_SERVICE_KEY = os.getenv("SUPABASE_KEY")  # Use service role key for admin operations

# Validate credentials before initializing
if not SUPABASE_URL or not SUPABASE_SERVICE_KEY:
    logger.critical("Missing Supabase credentials. Check SUPABASE_URL and SUPABASE_SERVICE_KEY in .env file.")
    raise ValueError("Missing Supabase credentials")

# Initialize Supabase client with error handling
try:
    supabase = create_client(SUPABASE_URL, SUPABASE_SERVICE_KEY)
    logger.info("Supabase client initialized successfully with admin privileges")
except Exception as e:
    logger.critical(f"Failed to initialize Supabase client: {str(e)}")
    raise
