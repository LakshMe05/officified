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

# Data Model for Facilities
class Facility(BaseModel):
    facility_name: str
    facility_department: str
    facility_in_charge: str
    facility_capacity: str
    facility_location: str

# Add new facility
@router.post("/add_facility")
async def add_facility(facility: Facility):
    response = supabase.table("facilities").insert(facility.dict()).execute()
    if response.data:
        return {"message": "Facility added successfully"}
    raise HTTPException(status_code=400, detail="Failed to add facility")

# Get all facilities
@router.get("/get_facilities")
async def get_facilities():
    response = supabase.table("facilities").select("*").execute()
    if response.data:
        return response.data
    return []

# Update a facility
@router.put("/update_facility/{facility_id}")
async def update_facility(facility_id: str, facility: Facility):
    response = supabase.table("facilities").update(facility.dict()).eq("id", facility_id).execute()
    if response.data:
        return {"message": "Facility updated successfully"}
    raise HTTPException(status_code=404, detail="Facility not found")

# Delete a facility
@router.delete("/delete_facility/{facility_id}")
async def delete_facility(facility_id: str):
    existing_facility = supabase.table("facilities").select("id").eq("id", facility_id).execute()
    if not existing_facility.data:
        raise HTTPException(status_code=404, detail="Facility not found")
    
    response = supabase.table("facilities").delete().eq("id", facility_id).execute()
    if response.data:
        return {"message": "Facility deleted successfully"}
    raise HTTPException(status_code=400, detail="Failed to delete facility")
