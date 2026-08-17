from fastapi import APIRouter, HTTPException, Depends, Query
from pydantic import BaseModel
from datetime import datetime
from typing import List, Optional
from database import supabase
import logging
from fastapi.security import OAuth2PasswordBearer

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

router = APIRouter()
oauth2_scheme = OAuth2PasswordBearer(tokenUrl="login")

# Event models
class EventBase(BaseModel):
    name: str
    start_time: datetime  # ✅ Correct (matches your DB)
    end_time: Optional[datetime]
    location: str
    description: str

    name: str
    date: str
    location: str
    description: str

class EventCreate(EventBase):
    pass
    
class EventUpdate(EventBase):
    id: str

class EventResponse(EventBase):
    id: str
    created_at: datetime
    
    class Config:
        orm_mode = True

# Helper function to get current user from token
async def get_current_user(token: str = Depends(oauth2_scheme)):
    try:
        user = supabase.auth.get_user(token)
        if not user:
            raise HTTPException(status_code=401, detail="Invalid token")
        return user
    except Exception as e:
        logger.error(f"Authentication error: {str(e)}")
        raise HTTPException(status_code=401, detail="Invalid authentication")

# Helper function to check if user is staff
async def is_staff_user(user = Depends(get_current_user)):
    try:
        user_id = user.user.id
        profile = supabase.table('profiles').select('role').eq('user_id', user_id).single().execute()
        
        if profile.data and profile.data['role'] in ['Staff']:
            return True
        return False
    except Exception as e:
        logger.error(f"Role check error: {str(e)}")
        return False

# Get all events (public endpoint - no authentication required)
@router.get("/events")
async def get_events(
    limit: int = Query(20, ge=1, le=100),
    offset: int = Query(0, ge=0),
    upcoming_only: bool = Query(False)
):
    try:
        query = supabase.table('events').select('*').order('start_time', desc=False)
        
        if upcoming_only:
            today = datetime.now().strftime('%Y-%m-%d')
            query = query.gte('date', today)
            
        query = query.limit(limit).offset(offset)
        
        result = query.execute()
        
        if result.data:
            for event in result.data:
                if 'date' in event:
                    try:
                        date_obj = datetime.strptime(event['date'], '%Y-%m-%d')
                        event['date'] = date_obj.strftime('%B %d, %Y')
                    except ValueError:
                        pass
            return result.data
        return []
    
    except Exception as e:
        logger.error(f"Error fetching events: {str(e)}")
        raise HTTPException(status_code=500, detail="Failed to fetch events")

# Get a specific event by ID (public endpoint)
@router.get("/events/{event_id}")
async def get_event(event_id: str):
    try:
        result = supabase.table('events').select('*').eq('id', event_id).single().execute()
        
        if result.data:
            if 'date' in result.data:
                try:
                    date_obj = datetime.strptime(result.data['date'], '%Y-%m-%d')
                    result.data['date'] = date_obj.strftime('%B %d, %Y')
                except ValueError:
                    pass
            return result.data
        
        raise HTTPException(status_code=404, detail="Event not found")
    
    except Exception as e:
        logger.error(f"Error fetching event {event_id}: {str(e)}")
        raise HTTPException(status_code=500, detail="Failed to fetch event")

# Create a new event (staff/teacher only)
@router.post("/events", status_code=201)
async def create_event(event: EventCreate, is_staff: bool = Depends(is_staff_user)):
    if not is_staff:
        raise HTTPException(status_code=403, detail="Only staff members can create events")
    
    try:
        event_data = event.dict()
        result = supabase.table('events').insert(event_data).execute()
        
        if result.data:
            return result.data[0]
        
        raise HTTPException(status_code=400, detail="Failed to create event")
    
    except Exception as e:
        logger.error(f"Error creating event: {str(e)}")
        raise HTTPException(status_code=500, detail="Failed to create event")

# Update an existing event (staff/teacher only)
@router.put("/events/{event_id}")
async def update_event(event_id: str, event: EventUpdate, is_staff: bool = Depends(is_staff_user)):
    if not is_staff:
        raise HTTPException(status_code=403, detail="Only staff members can update events")
    
    try:
        event_data = event.dict(exclude={'id'})
        result = supabase.table('events').update(event_data).eq('id', event_id).execute()
        
        if result.data:
            return result.data[0]
        
        raise HTTPException(status_code=404, detail="Event not found")
    
    except Exception as e:
        logger.error(f"Error updating event {event_id}: {str(e)}")
        raise HTTPException(status_code=500, detail="Failed to update event")

# Delete an event (staff/teacher only)
@router.delete("/events/{event_id}")
async def delete_event(event_id: str, is_staff: bool = Depends(is_staff_user)):
    if not is_staff:
        raise HTTPException(status_code=403, detail="Only staff members can delete events")
    
    try:
        result = supabase.table('events').delete().eq('id', event_id).execute()
        
        if result.data:
            return {"message": "Event deleted successfully"}
        
        raise HTTPException(status_code=404, detail="Event not found")
    
    except Exception as e:
        logger.error(f"Error deleting event {event_id}: {str(e)}")
        raise HTTPException(status_code=500, detail="Failed to delete event")
