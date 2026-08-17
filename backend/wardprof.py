from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from supabase import create_client
import os
from dotenv import load_dotenv

# Load environment variables from .env file
load_dotenv()

# FastAPI app instance
app = FastAPI()

# Secure Supabase Configuration
SUPABASE_URL = os.getenv("SUPABASE_URL")
SUPABASE_KEY = os.getenv("SUPABASE_KEY")
supabase = create_client(SUPABASE_URL, SUPABASE_KEY)

# Enable CORS (Required for Flutter frontend to access FastAPI)
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Allow requests from any origin (change in production)
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

@app.get("/")
def root():
    return {"message": "Welcome to Officified API with Supabase!"}

# Endpoint to fetch student's profile based on parent's email
@app.get("/parent/{pmailid}")
async def get_ward_profile(pmailid: str):
    """
    Fetch student(s) details based on parent email (pmailid in parent table, parentmail in student table)
    """
    # Check if the parent exists in the "parent" table
    parent_response = supabase.table("parent").select("*").eq("pmailid", pmailid).execute()
    if not parent_response.data:
        raise HTTPException(status_code=404, detail="Parent not found")

    # Fetch student(s) linked to this parent from the "student" table
    student_response = supabase.table("student").select("*").eq("parentmail", pmailid).execute()
    if not student_response.data:
        raise HTTPException(status_code=404, detail="No student linked to this parent")

    return {"students": student_response.data}  # Return all linked students

