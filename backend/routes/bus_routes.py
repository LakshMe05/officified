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
class BusRoute(BaseModel):
    busNumber: str
    routeName: str
    operatingHours: str
    coverageAreas: str
    feedback: str

# Add a new bus route
@router.post("/add_bus")
async def add_bus(bus: BusRoute):
    response = supabase.table("bus_routes").insert(bus.dict()).execute()
    if response.data:
        return {"message": "Bus route added successfully"}
    raise HTTPException(status_code=400, detail="Failed to add bus route")

# Get all bus routes
@router.get("/get_buses")
async def get_buses():
    response = supabase.table("bus_routes").select("*").execute()
    if response.data:
        return response.data
    return []

# Update a bus route
@router.put("/update_bus/{bus_number}")
async def update_bus(bus_number: str, bus: BusRoute):
    response = supabase.table("bus_routes").update(bus.dict()).eq("busNumber", bus_number).execute()
    if response.data:
        return {"message": "Bus route updated successfully"}
    raise HTTPException(status_code=404, detail="Bus route not found")

# Delete a bus route
@router.delete("/delete_bus/{bus_number}")
async def delete_bus(bus_number: str):
    existing_bus = supabase.table("bus_routes").select("busNumber").eq("busNumber", bus_number).execute()
    if not existing_bus.data:
        raise HTTPException(status_code=404, detail="Bus route not found")
    
    response = supabase.table("bus_routes").delete().eq("busNumber", bus_number).execute()
    if response.data:
        return {"message": "Bus route deleted successfully"}
    raise HTTPException(status_code=400, detail="Failed to delete bus route")
