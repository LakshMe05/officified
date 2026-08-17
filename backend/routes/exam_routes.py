from fastapi import APIRouter, HTTPException
from pydantic import BaseModel
import os
from dotenv import load_dotenv
from supabase import create_client

# Load environment variables
load_dotenv()
SUPABASE_URL = os.getenv("SUPABASE_URL")
SUPABASE_ANON_KEY = os.getenv("SUPABASE_ANON_KEY")

# Ensure Supabase credentials are available
if not SUPABASE_URL or not SUPABASE_ANON_KEY:
    raise ValueError("Supabase credentials are missing in the .env file")

# Initialize Supabase Client
supabase = create_client(SUPABASE_URL, SUPABASE_ANON_KEY)

# FastAPI Router
router = APIRouter()

# Data Model
class ExamAnnouncement(BaseModel):
    examName: str
    course: str
    examCode: str
    academicYear: str
    venue: str
    hallNumber: str

# Add new exam announcement
@router.post("/add_exam")
async def add_exam(exam: ExamAnnouncement):
    response = supabase.table("exam_announcements").insert(exam.dict()).execute()
    if response.data:
        return {"message": "Exam announcement added successfully"}
    raise HTTPException(status_code=400, detail="Failed to add exam")

# Get all exams
@router.get("/get_exams")
async def get_exams():
    response = supabase.table("exam_announcements").select("*").execute()
    if response.data:
        return response.data
    return []

# Update an exam announcement
@router.put("/update_exam/{exam_code}")
async def update_exam(exam_code: str, exam: ExamAnnouncement):
    response = supabase.table("exam_announcements").update(exam.dict()).eq("examCode", exam_code).execute()
    if response.data:
        return {"message": "Exam updated successfully"}
    raise HTTPException(status_code=404, detail="Exam not found")

# Delete an exam announcement
@router.delete("/delete_exam/{exam_code}")
async def delete_exam(exam_code: str):
    existing_exam = supabase.table("exam_announcements").select("examCode").eq("examCode", exam_code).execute()
    if not existing_exam.data:
        raise HTTPException(status_code=404, detail="Exam not found")
    
    response = supabase.table("exam_announcements").delete().eq("examCode", exam_code).execute()
    if response.data:
        return {"message": "Exam deleted successfully"}
    raise HTTPException(status_code=400, detail="Failed to delete exam")
