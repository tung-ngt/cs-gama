/**
* Name: drawmap
* Based on the internal empty template. 
* Author: Nguyen Thanh Tung, Nguyen Viet Tung
* Tags: 
*/


model drawmap

global {
    geometry shape <- rectangle(160, 90);
    
    bool draw_grid <- true;
}


species game_map {
	geometry shape <- world.shape;
    geometry free_space;
    
    geometry t_spawn_area;
    geometry ct_spawn_area;
    
    geometry bomb_site;
    
	list<geometry> obstacles;
	geometry obstacle_union;
	
	
	
	
	init {
		obstacles <- [
			rectangle(160, 2) at_location {80, 1}
			,rectangle(160, 2) at_location {80, 89}
			,rectangle(2, 90) at_location {1, 45}
			,rectangle(2, 90) at_location {159, 45}
			,rectangle(76, 10) at_location {40, 7}
			,rectangle(76, 10) at_location {40, 30.5}
			,rectangle(43.5, 52.5) at_location {23.75, 61.75}
			,polygon([{45.5, 35.5}, {70, 35.5}, {45.5, 50}])
			,rectangle(3, 10) at_location {120, 7}
			,rectangle(3, 10) at_location {120, 22}
			,rectangle(36.5, 3) at_location {139.75, 22}
			,rectangle(44.5, 10) at_location {67.75, 75.5}
//			,rectangle(32.5, 10) at_location {121.75, 75.5}
			,rectangle(20, 10) at_location {128.5, 44.5}
		];
		
		obstacle_union <- union(obstacles);
        free_space <- shape - obstacle_union;
        
      	t_spawn_area <- free_space intersection (rectangle(15, 15) at_location {12, 18.5});
        ct_spawn_area <- free_space intersection (rectangle(20, 10) at_location {130, 84});
        
        bomb_site <- free_space intersection (rectangle(31, 24) at_location {128.5, 46});
        
        write "Total obstacles: " + length(obstacles);
        write "Free space area: " + free_space.area + " / " + shape.area;
        write "Free space coverage: " + (free_space.area / shape.area * 100) with_precision 2 + "%";
	}
	
	aspect draw_map {
		draw free_space color: #lightgray border: #black;
		draw obstacle_union color: #dimgray border: #black;
		draw t_spawn_area color: #lightgreen border: #green;
		draw ct_spawn_area color: #lightgreen border: #green;
		draw bomb_site  color: rgb(255, 200, 200, 50) border: #red;
		
		
		if draw_grid {
	        loop i from: 0 to: 16 {
	            draw line([{i*10, 0}, {i*10, 90}]) color: #darkgray;
	            draw string(i*10) color: #black font: font("Arial", 14) at: {i*10, 2};
	        }
	        loop i from: 0 to: 9 {
	            draw line([{0, i*10}, {160, i*10}]) color: #darkgray;
	            draw string(i*10) color: #black font: font("Arial", 14) at: {2, i*10};
	        }
        }
        
	}
}

experiment map_test type: gui {
	point mouse_location <- #user_location;
    init {
   		create game_map;
    }
    
    output synchronized: true {
        display map_view type: java2D {
            species game_map aspect: draw_map;
            
            graphics "mouse_info" {
                draw circle(2) at: #user_location color: #red border: #black;
                draw "X: " + (mouse_location.x with_precision 1) + " Y: " + (mouse_location.y with_precision 1) 
                    color: #black font: font("Arial", 12, #bold) 
                    at: {mouse_location.x + 3, mouse_location.y - 3};
            }
            
            event #mouse_move {
            	mouse_location <- #user_location;
            }
        }
    }
    
}
