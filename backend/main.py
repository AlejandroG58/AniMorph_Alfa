# main.py - Backend FastAPI para AniMorph
from fastapi import FastAPI, File, UploadFile, Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer, OAuth2PasswordRequestForm
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, EmailStr
from typing import Optional, List
import mysql.connector
from mysql.connector import Error
import bcrypt
import jwt
from datetime import datetime, timedelta
import uuid
import os
from PIL import Image
import io
import base64

# Configuración
SECRET_KEY = os.getenv("SECRET_KEY", "tu_clave_secreta_muy_segura_cambiala")
ALGORITHM = "HS256"
ACCESS_TOKEN_EXPIRE_MINUTES = 30

# Configuración de MySQL
DB_CONFIG = {
    "host": os.getenv("DB_HOST", "localhost"),
    "user": os.getenv("DB_USER", "animorph_user"),
    "password": os.getenv("DB_PASSWORD", "tu_password"),
    "database": os.getenv("DB_NAME", "animorph_db")
}

app = FastAPI(title="AniMorph API", version="1.0.0")

# CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

oauth2_scheme = OAuth2PasswordBearer(tokenUrl="token")

# Modelos Pydantic
class UserCreate(BaseModel):
    email: EmailStr
    password: str

class UserLogin(BaseModel):
    email: EmailStr
    password: str

class Token(BaseModel):
    access_token: str
    token_type: str

class ImageResponse(BaseModel):
    id: int
    original_url: str
    transformed_url: str
    style: str
    created_at: str

# Utilidades de Base de Datos
def get_db_connection():
    try:
        connection = mysql.connector.connect(**DB_CONFIG)
        return connection
    except Error as e:
        print(f"Error conectando a MySQL: {e}")
        return None

def create_tables():
    """Crea las tablas si no existen"""
    connection = get_db_connection()
    if connection:
        cursor = connection.cursor()
        
        # Tabla de usuarios
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS users (
                id INT PRIMARY KEY AUTO_INCREMENT,
                email VARCHAR(255) UNIQUE NOT NULL,
                password_hash VARCHAR(255) NOT NULL,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        """)
        
        # Tabla de imágenes
        cursor.execute("""
            CREATE TABLE IF NOT EXISTS images (
                id INT PRIMARY KEY AUTO_INCREMENT,
                user_id INT,
                original_url TEXT,
                transformed_url TEXT,
                style VARCHAR(50),
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
            )
        """)
        
        connection.commit()
        cursor.close()
        connection.close()

# Utilidades de Autenticación
def hash_password(password: str) -> str:
    return bcrypt.hashpw(password.encode('utf-8'), bcrypt.gensalt()).decode('utf-8')

def verify_password(password: str, hashed: str) -> bool:
    return bcrypt.checkpw(password.encode('utf-8'), hashed.encode('utf-8'))

def create_access_token(data: dict):
    to_encode = data.copy()
    expire = datetime.utcnow() + timedelta(minutes=ACCESS_TOKEN_EXPIRE_MINUTES)
    to_encode.update({"exp": expire})
    return jwt.encode(to_encode, SECRET_KEY, algorithm=ALGORITHM)

def get_current_user(token: str = Depends(oauth2_scheme)):
    credentials_exception = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="No se pudo validar las credenciales",
        headers={"WWW-Authenticate": "Bearer"},
    )
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        email: str = payload.get("sub")
        if email is None:
            raise credentials_exception
        return email
    except jwt.PyJWTError:
        raise credentials_exception

# Función simulada de transformación IA (reemplazar con modelo real)
def transform_image_with_ai(image_data: bytes, style: str) -> bytes:
    """
    Esta función debe implementarse con el modelo AnimeGANv2 o similar.
    Por ahora, retorna la misma imagen como placeholder.
    
    Implementación real requeriría:
    - Cargar modelo AnimeGANv2
    - Preprocesar imagen
    - Aplicar transformación
    - Postprocesar resultado
    """
    # TODO: Integrar modelo de IA real
    # from animegan import transform
    # return transform(image_data, style)
    
    return image_data  # Placeholder

def save_image_to_storage(image_data: bytes, filename: str) -> str:
    """
    Guarda la imagen en el almacenamiento y retorna la URL.
    En producción, usar S3, Google Cloud Storage, etc.
    """
    storage_path = f"storage/images/{filename}"
    os.makedirs(os.path.dirname(storage_path), exist_ok=True)
    
    with open(storage_path, "wb") as f:
        f.write(image_data)
    
    # Retornar URL (en producción sería URL del CDN)
    return f"/api/images/{filename}"

# Endpoints
@app.on_event("startup")
async def startup_event():
    create_tables()

@app.get("/")
async def root():
    return {"message": "AniMorph API v1.0", "status": "online"}

@app.post("/api/auth/register", response_model=Token)
async def register(user: UserCreate):
    connection = get_db_connection()
    if not connection:
        raise HTTPException(status_code=500, detail="Error de conexión a la base de datos")
    
    cursor = connection.cursor()
    
    # Verificar si el usuario ya existe
    cursor.execute("SELECT id FROM users WHERE email = %s", (user.email,))
    if cursor.fetchone():
        cursor.close()
        connection.close()
        raise HTTPException(status_code=400, detail="El correo ya está registrado")
    
    # Crear usuario
    password_hash = hash_password(user.password)
    cursor.execute(
        "INSERT INTO users (email, password_hash) VALUES (%s, %s)",
        (user.email, password_hash)
    )
    connection.commit()
    cursor.close()
    connection.close()
    
    # Generar token
    access_token = create_access_token(data={"sub": user.email})
    return {"access_token": access_token, "token_type": "bearer"}

@app.post("/api/auth/login", response_model=Token)
async def login(user: UserLogin):
    connection = get_db_connection()
    if not connection:
        raise HTTPException(status_code=500, detail="Error de conexión a la base de datos")
    
    cursor = connection.cursor()
    cursor.execute("SELECT password_hash FROM users WHERE email = %s", (user.email,))
    result = cursor.fetchone()
    cursor.close()
    connection.close()
    
    if not result or not verify_password(user.password, result[0]):
        raise HTTPException(status_code=401, detail="Credenciales inválidas")
    
    access_token = create_access_token(data={"sub": user.email})
    return {"access_token": access_token, "token_type": "bearer"}

@app.post("/api/transform", response_model=ImageResponse)
async def transform_image(
    file: UploadFile = File(...),
    style: str = "shonen",
    current_user: str = Depends(get_current_user)
):
    """
    Transforma una imagen al estilo anime seleccionado
    """
    # Validar tipo de archivo
    if file.content_type not in ["image/jpeg", "image/png", "image/jpg"]:
        raise HTTPException(status_code=400, detail="Formato de imagen no válido")
    
    # Leer imagen
    image_data = await file.read()
    
    # Validar tamaño (máx 10MB)
    if len(image_data) > 10 * 1024 * 1024:
        raise HTTPException(status_code=400, detail="La imagen es muy grande (máx 10MB)")
    
    # Generar nombres únicos
    original_filename = f"{uuid.uuid4()}_original.jpg"
    transformed_filename = f"{uuid.uuid4()}_transformed.jpg"
    
    # Guardar imagen original
    original_url = save_image_to_storage(image_data, original_filename)
    
    # Transformar con IA
    transformed_data = transform_image_with_ai(image_data, style)
    
    # Guardar imagen transformada
    transformed_url = save_image_to_storage(transformed_data, transformed_filename)
    
    # Guardar en base de datos
    connection = get_db_connection()
    cursor = connection.cursor()
    
    # Obtener user_id
    cursor.execute("SELECT id FROM users WHERE email = %s", (current_user,))
    user_id = cursor.fetchone()[0]
    
    # Insertar registro de imagen
    cursor.execute(
        """INSERT INTO images (user_id, original_url, transformed_url, style) 
           VALUES (%s, %s, %s, %s)""",
        (user_id, original_url, transformed_url, style)
    )
    image_id = cursor.lastrowid
    connection.commit()
    
    # Obtener registro completo
    cursor.execute(
        "SELECT id, original_url, transformed_url, style, created_at FROM images WHERE id = %s",
        (image_id,)
    )
    result = cursor.fetchone()
    cursor.close()
    connection.close()
    
    return ImageResponse(
        id=result[0],
        original_url=result[1],
        transformed_url=result[2],
        style=result[3],
        created_at=str(result[4])
    )

@app.get("/api/history", response_model=List[ImageResponse])
async def get_history(current_user: str = Depends(get_current_user)):
    """
    Obtiene el historial de imágenes del usuario
    """
    connection = get_db_connection()
    cursor = connection.cursor()
    
    cursor.execute("SELECT id FROM users WHERE email = %s", (current_user,))
    user_id = cursor.fetchone()[0]
    
    cursor.execute(
        """SELECT id, original_url, transformed_url, style, created_at 
           FROM images WHERE user_id = %s ORDER BY created_at DESC""",
        (user_id,)
    )
    
    results = cursor.fetchall()
    cursor.close()
    connection.close()
    
    return [
        ImageResponse(
            id=r[0],
            original_url=r[1],
            transformed_url=r[2],
            style=r[3],
            created_at=str(r[4])
        )
        for r in results
    ]

@app.delete("/api/images/{image_id}")
async def delete_image(image_id: int, current_user: str = Depends(get_current_user)):
    """
    Elimina una imagen del historial
    """
    connection = get_db_connection()
    cursor = connection.cursor()
    
    cursor.execute("SELECT id FROM users WHERE email = %s", (current_user,))
    user_id = cursor.fetchone()[0]
    
    # Verificar que la imagen pertenece al usuario
    cursor.execute(
        "SELECT id FROM images WHERE id = %s AND user_id = %s",
        (image_id, user_id)
    )
    
    if not cursor.fetchone():
        cursor.close()
        connection.close()
        raise HTTPException(status_code=404, detail="Imagen no encontrada")
    
    cursor.execute("DELETE FROM images WHERE id = %s", (image_id,))
    connection.commit()
    cursor.close()
    connection.close()
    
    return {"message": "Imagen eliminada correctamente"}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)