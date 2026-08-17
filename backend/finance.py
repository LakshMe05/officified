from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
from typing import List
import os
from dotenv import load_dotenv
from supabase import create_client, Client
from fastapi.middleware.cors import CORSMiddleware

# Load environment variables
load_dotenv()
SUPABASE_URL = os.getenv("SUPABASE_URL")
SUPABASE_ANON_KEY = os.getenv("SUPABASE_ANON_KEY")

# Ensure Supabase credentials are set
if not SUPABASE_URL or not SUPABASE_ANON_KEY:
    raise ValueError("ERROR: Supabase credentials are missing. Check your .env file.")

# Initialize Supabase client
supabase: Client = create_client(SUPABASE_URL, SUPABASE_ANON_KEY)

# FastAPI App
app = FastAPI()

# Enable CORS for frontend communication
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Change to frontend URL if needed
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Pydantic Model for Student Finance
class StudentFinanceSchema(BaseModel):
    studentName: str
    admissionNumber: str
    amount: float

# Add a new student's finance details
@app.post("/add-student-finance", response_model=dict)
def add_student_finance(student: StudentFinanceSchema):
    # Check if student already exists
    response = supabase.table("finance").select("*").eq("admissionNumber", student.admissionNumber).execute()
    if response.data:
        raise HTTPException(status_code=400, detail="Student with this admission number already exists.")

    # Insert new student record
    new_student = {
        "studentName": student.studentName,
        "admissionNumber": student.admissionNumber,
        "amount": student.amount,
    }
    result = supabase.table("finance").insert(new_student).execute()
    
    if result.error:
        raise HTTPException(status_code=500, detail="Failed to add student record")

    return {"message": "Student finance record added successfully", "student": result.data}

# Get student finance details by admission number
@app.get("/student-finance/{admission_number}", response_model=StudentFinanceSchema)
def get_student_finance(admission_number: str):
    response = supabase.table("finance").select("*").eq("admissionNumber", admission_number).single().execute()
    
    if not response.data:
        raise HTTPException(status_code=404, detail="Student finance details not found")

    return response.data

# Get all student finance records
@app.get("/all-student-finances", response_model=List[StudentFinanceSchema])
def get_all_student_finances():
    response = supabase.table("finance").select("*").execute()
    
    if response.error:
        raise HTTPException(status_code=500, detail="Error retrieving records")

    return response.data
