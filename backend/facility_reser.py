from fastapi import FastAPI, HTTPException, BackgroundTasks
from pydantic import BaseModel
import os
from dotenv import load_dotenv
from supabase import create_client
from datetime import datetime, time
import asyncio
from apscheduler.schedulers.asyncio import AsyncIOScheduler

# Load environment variables
load_dotenv()
SUPABASE_URL = os.getenv("SUPABASE_URL")
SUPABASE_ANON_KEY = os.getenv("SUPABASE_ANON_KEY")

# Ensure Supabase credentials are available
if not SUPABASE_URL or not SUPABASE_ANON_KEY:
    raise ValueError("Supabase credentials are missing in the .env file")

# Initialize Supabase Client
supabase = create_client(SUPABASE_URL, SUPABASE_ANON_KEY)

# FastAPI App
app = FastAPI()

# Setup scheduler
scheduler = AsyncIOScheduler()

# Data Model
class FacilityReservation(BaseModel):
    reservation_date: str
    group_name: str
    program_details: str

# Function to delete expired reservations
async def delete_expired_reservations():
    today = datetime.now().date().isoformat()
    try:
        # Delete all reservations with dates before today
        supabase.table("facility_reservations").delete().lt("reservation_date", today).execute()
        print(f"Expired reservations deleted at {datetime.now()}")
    except Exception as e:
        print(f"Error deleting expired reservations: {e}")

# Route to manually trigger deletion of expired reservations
@app.post("/delete_expired_reservations")
async def trigger_delete_expired():
    await delete_expired_reservations()
    return {"message": "Expired reservations deleted successfully"}

# Route to add a new facility reservation
@app.post("/add_reservation")
async def add_reservation(reservation: FacilityReservation):
    # Check if reservation date is in the past
    reservation_date = datetime.fromisoformat(reservation.reservation_date.replace('Z', '+00:00')).date()
    today = datetime.now().date()
    
    if reservation_date <= today:
        raise HTTPException(status_code=400, detail="Cannot create reservations for past or current dates")
    
    response = supabase.table("facility_reservations").insert(reservation.dict()).execute()
    if response.data:
        return {"message": "Reservation added successfully"}
    raise HTTPException(status_code=400, detail="Failed to add reservation")

# Route to get all reservations
@app.get("/get_reservations")
async def get_reservations():
    # First delete any expired reservations
    await delete_expired_reservations()
    
    # Then get current reservations
    response = supabase.table("facility_reservations").select("*").execute()
    if response.data:
        return response.data
    return []

# Route to update an existing reservation
@app.put("/update_reservation/{reservation_id}")
async def update_reservation(reservation_id: int, reservation: FacilityReservation):
    # Check if reservation date is in the past
    reservation_date = datetime.fromisoformat(reservation.reservation_date.replace('Z', '+00:00')).date()
    today = datetime.now().date()
    
    if reservation_date <= today:
        raise HTTPException(status_code=400, detail="Cannot update to past or current dates")
    
    response = supabase.table("facility_reservations").update(reservation.dict()).eq("id", reservation_id).execute()
    if response.data:
        return {"message": "Reservation updated successfully"}
    raise HTTPException(status_code=404, detail="Reservation not found")

# Route to delete a reservation
@app.delete("/delete_reservation/{reservation_id}")
async def delete_reservation(reservation_id: int):
    existing_reservation = supabase.table("facility_reservations").select("id").eq("id", reservation_id).execute()
    if not existing_reservation.data:
        raise HTTPException(status_code=404, detail="Reservation not found")
    
    response = supabase.table("facility_reservations").delete().eq("id", reservation_id).execute()
    if response.data:
        return {"message": "Reservation deleted successfully"}
    raise HTTPException(status_code=400, detail="Failed to delete reservation")

# Schedule the deletion task to run every day at midnight
@app.on_event("startup")
async def startup_event():
    scheduler.add_job(delete_expired_reservations, 'cron', hour=0, minute=0)
    scheduler.start()
    
    # Also run once on startup to clean any expired reservations
    await delete_expired_reservations()

@app.on_event("shutdown")
async def shutdown_event():
    scheduler.shutdown()