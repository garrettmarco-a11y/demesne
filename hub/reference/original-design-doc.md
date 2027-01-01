<!-- Copied from "Demesne Python Game Design Doc.md" on 2026-12-30. Only the embedded stock diagram is left out. -->
## **1\. Technical Design Document: *Demesne***

### **A. Core Architecture**

To ensure scalability, we will use a **Modular "Manager" Pattern**. Instead of one giant file, we will separate concerns:

* **GameEngine**: Manages the main loop and turn transitions.  
* **EntityManager**: Handles the Lord’s stats and human population data.  
* **MapManager**: Handles the province graph and rendering.  
* **EventManager**: Loads external JSON/YAML files and triggers logic.

### **B. Data Structures**

* **The Lord:** A class containing nested dictionaries for Physical, Mental, and Social attributes.  
* **The Map:** A list of Province objects. Each object contains neighbors (list of IDs), population, and owner.  
* **Events:** A separate events.json file. This allows you to write content without touching the core Python logic.

### **C. The Turn Loop**

1. **Start Turn:** Background processes ("little e" events) calculate population growth, resource decay, or passive corruption.  
2. **Player Phase:** Player consumes Action Points.  
3. **Check Triggers:** After each action, the engine checks if conditions for a "Capital E" Event are met.  
4. **End Turn:** Save state and refresh Action Points.

---

## **2\. Implementation: The Prototype Engine**

For the graphics, I recommend **Pygame CE**. It's the community-strengthened version of Pygame, perfect for 2D standalone apps and asset loading.

### **Initial Project Structure**

Plaintext  
Demesne/  
│  
├── main.py          \# Entry point and Game Loop  
├── engine.py        \# Core logic and turn management  
├── data/  
│   └── events.json  \# External event library  
└── assets/          \# Sprites and Map images

### **The Code: Basic Framework**



Python  
import pygame  
import json

\# \--- Constants \---  
SCREEN\_WIDTH \= 1024  
SCREEN\_HEIGHT \= 768  
FPS \= 60

\# \--- Core Classes \---

class Lord:  
    def \_\_init\_\_(self):  
        \# World of Darkness inspired stat array  
        self.stats \= {  
            "Physical": {"Strength": 1, "Dexterity": 1, "Stamina": 1},  
            "Mental":   {"Intelligence": 1, "Perception": 1, "Resolve": 1},  
            "Social":   {"Charisma": 1, "Manipulation": 1, "Composure": 1}  
        }  
        self.action\_points \= 3  
        self.max\_action\_points \= 3

class Province:  
    def \_\_init\_\_(self, name, neighbors):  
        self.name \= name  
        self.neighbors \= neighbors \# List of province names/IDs  
        self.population \= 100  
        self.growth\_rate \= 1.05

class GameEngine:  
    def \_\_init\_\_(self):  
        self.lord \= Lord()  
        self.provinces \= \[\]  
        self.turn\_count \= 1  
          
    def process\_background\_events(self):  
        """The 'little e' events: Background calculations."""  
        for p in self.provinces:  
            p.population \= int(p.population \* p.growth\_rate)  
        print(f"Turn {self.turn\_count}: Background processing complete.")

    def advance\_turn(self):  
        self.process\_background\_events()  
        self.turn\_count \+= 1  
        self.lord.action\_points \= self.lord.max\_action\_points

\# \--- Main Application \---

def main():  
    pygame.init()  
    screen \= pygame.display.set\_mode((SCREEN\_WIDTH, SCREEN\_HEIGHT))  
    pygame.display.set\_caption("Demesne \- Immortal Lord Simulator")  
    clock \= pygame.time.Clock()  
      
    engine \= GameEngine()  
    \# Dummy province for testing  
    engine.provinces.append(Province("The Black Ridge", \[\]))

    running \= True  
    while running:  
        \# 1\. Event Handling  
        for event in pygame.event.get():  
            if event.type \== pygame.QUIT:  
                running \= False  
              
            \# Simple turn advancement trigger for testing  
            if event.type \== pygame.KEYDOWN:  
                if event.key \== pygame.K\_SPACE:  
                    engine.advance\_turn()

        \# 2\. Update Logic (if needed)

        \# 3\. Rendering  
        screen.fill((20, 20, 30)) \# Dark background  
          
        \# Basic UI Text  
        font \= pygame.font.SysFont("Arial", 24\)  
        text \= font.render(f"Turn: {engine.turn\_count} \| Actions: {engine.lord.action\_points}", True, (255, 255, 255))  
        screen.blit(text, (20, 20))  
          
        pygame.display.flip()  
        clock.tick(FPS)

    pygame.quit()

if \_\_name\_\_ \== "\_\_main\_\_":  
    main()

---

## **3\. Implementation Instructions**

1. **Install Pygame CE:** Open your terminal and run pip install pygame-ce.  
2. **Externalizing Events:** To handle your "Capital E" Events, we will eventually use a json loader.  
   * *Self-Correction/Pro-tip:* When building the province map, instead of hardcoding \$(x, y)\$ coordinates, we should create a JSON file that defines each province's polygon points. This makes the map "data-driven" rather than hard-coded.

### **Next Steps for us to discuss:**

* **The Province Map:** Should we use an image of a map where we click specific colors (Color-keying), or should we define provinces as geometric shapes (Polygons) in the code?  
* **The Action System:** What are some examples of actions the Lord can take? This will help me build the ActionHandler logic.  
* **Save System:** Since we have a nested dictionary for the Lord and objects for Provinces, we should use the json module to serialize these objects into a dictionary before saving.

