package com.example.hello;

import org.springframework.boot.CommandLineRunner;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.context.annotation.Bean;

@SpringBootApplication
public class HelloApplication {

	public static void main(String[] args) {
		SpringApplication.run(HelloApplication.class, args);
	}

	// Writes one row to MySQL each time the app starts, proving the DB connection works.
	@Bean
	CommandLineRunner saveGreeting(GreetingRepository repository) {
		return args -> repository.save(new Greeting("Hello World"));
	}
}
