package com.example.hello;

import java.util.List;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
public class HelloController {

	private final GreetingRepository repository;

	public HelloController(GreetingRepository repository) {
		this.repository = repository;
	}

	@GetMapping("/")
	public String hello() {
		return "Hello World from Spring Boot! Rows in MySQL greeting table: " + repository.count();
	}

	@GetMapping("/greetings")
	public List<Greeting> greetings() {
		return repository.findAll();
	}
}
