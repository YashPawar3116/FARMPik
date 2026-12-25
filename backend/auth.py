import hashlib,hmac,secrets,uuid,re
from datetime import datetime,timedelta,timezone
from fastapi import Header,HTTPException
from .db import transaction,sql,one,stamp

def hash_secret(password,salt=None):
    salt=salt or secrets.token_hex(16)
    key=hashlib.scrypt(password.encode(),salt=bytes.fromhex(salt),n=2**14,r=8,p=1,dklen=32)
    return salt+":"+key.hex()
def check_password(password,encoded):
    try:return hmac.compare_digest(hash_secret(password,encoded.split(":",1)[0]),encoded)
    except ValueError:return False
def token_digest(token):return hashlib.sha256(token.encode()).hexdigest()
def issue(db,user_id):
    token=secrets.token_urlsafe(40)
    expires=(datetime.now(timezone.utc)+timedelta(days=14)).isoformat()
    sql(db,"DELETE FROM sessions WHERE expires<?",(stamp(),))
    sql(db,"INSERT INTO sessions(token_hash,user_id,expires) VALUES(?,?,?)",(token_digest(token),user_id,expires))
    return token
def public(user):return {k:user[k] for k in ("id","username","name","role","district","taluka","village")}
def user(authorization:str=Header(default="")):
    if not authorization.startswith("Bearer "):raise HTTPException(401,"Sign in to continue.")
    token=authorization[7:]
    if len(token)>200:raise HTTPException(401,"Invalid session.")
    with transaction() as db:
        row=one(db,"SELECT a.* FROM accounts a JOIN sessions s ON s.user_id=a.id WHERE s.token_hash=? AND s.expires>?",(token_digest(token),stamp()))
    if not row:raise HTTPException(401,"Session expired. Sign in again.")
    return row
